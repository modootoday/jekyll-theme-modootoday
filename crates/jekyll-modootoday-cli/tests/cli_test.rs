use std::fs;
use std::process::Command;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_audit::{audit_site_with_config, AuditConfig};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-cli-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn bin() -> &'static str {
    env!("CARGO_BIN_EXE_jekyll-modootoday")
}

#[test]
fn cli_build_shard_depth_1_and_2_pass_audit_with_zero_findings() {
    for depth in [1u8, 2u8] {
        let src = tmp_dir(&format!("sh{depth}-src"));
        let dst = tmp_dir(&format!("sh{depth}-dst"));
        fs::create_dir_all(src.join("docs")).unwrap();
        fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();
        for i in 0..6 {
            fs::write(
                src.join(format!("docs/page-{i}.md")),
                format!("---\ntitle: Page {i}\n---\n# Page {i}\n\n```rust\nlet x = {i};\n```\n"),
            )
            .unwrap();
        }

        let out = Command::new(bin())
            .args([
                "build",
                src.to_str().unwrap(),
                dst.to_str().unwrap(),
                "--flat-urls",
                &format!("--shard-depth={depth}"),
                "--baseurl=/sub",
            ])
            .output()
            .unwrap();
        assert!(
            out.status.success(),
            "stderr: {}",
            String::from_utf8_lossy(&out.stderr)
        );
        assert!(dst.join("search.json").is_file());

        let report = audit_site_with_config(&AuditConfig {
            site_dir: dst.to_string_lossy().into_owned(),
            baseurl: "/sub".to_owned(),
        })
        .unwrap();
        assert_eq!(report.files_scanned, 7);
        assert_eq!(
            report.errors, 0,
            "depth={depth} findings: {:?}",
            report.findings
        );
        assert_eq!(
            report.warnings, 0,
            "depth={depth} findings: {:?}",
            report.findings
        );

        let _ = (fs::remove_dir_all(src), fs::remove_dir_all(dst));
    }
}

#[test]
fn cli_watch_once_and_no_search_flag_work() {
    let src = tmp_dir("watch-src");
    let dst = tmp_dir("watch-dst");
    fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();

    let out = Command::new(bin())
        .args([
            "watch",
            &format!("--source={}", src.display()),
            &format!("--dest={}", dst.display()),
            "--interval-ms=50",
            "--flat-urls",
            "--shard-depth=1",
            "--baseurl=/docs",
            "--no-search",
            "--once",
        ])
        .output()
        .unwrap();
    assert!(
        out.status.success(),
        "stderr: {}",
        String::from_utf8_lossy(&out.stderr)
    );
    let env: serde_json::Value = serde_json::from_slice(&out.stdout).unwrap();
    assert_eq!(env["ok"], true);
    assert_eq!(env["data"]["stats"]["rendered_pages"], 1);
    assert!(dst.join("index.html").is_file());
    assert!(!dst.join("search.json").is_file());

    // Invalid shard depth returns exit code 2.
    let bad = Command::new(bin())
        .args([
            "build",
            src.to_str().unwrap(),
            dst.to_str().unwrap(),
            "--shard-depth=3",
        ])
        .output()
        .unwrap();
    assert_eq!(bad.status.code(), Some(2));

    let _ = (fs::remove_dir_all(src), fs::remove_dir_all(dst));
}
