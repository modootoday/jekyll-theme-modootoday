use std::fs;
use std::io::{BufRead, BufReader, Read, Write};
use std::net::TcpStream;
use std::process::{Command, Stdio};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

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

#[test]
fn cli_serve_loopback_headers_traversal_rejection_and_sse() {
    let src = tmp_dir("srv-src");
    let dst = tmp_dir("srv-dst");
    let outside = tmp_dir("srv-out");
    fs::write(outside.join("secret.txt"), "TOPSECRET").unwrap();
    fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home v1\n").unwrap();

    // Non-loopback hosts must be rejected with exit code 2.
    let bad = Command::new(bin())
        .args([
            "serve",
            &format!("--source={}", src.display()),
            &format!("--dest={}", dst.display()),
            "--host=0.0.0.0",
            "--once",
        ])
        .output()
        .unwrap();
    assert_eq!(bad.status.code(), Some(2));

    // --once builds with --theme-shell and exits cleanly.
    let once = Command::new(bin())
        .args([
            "serve",
            &format!("--source={}", src.display()),
            &format!("--dest={}", dst.display()),
            "--port=0",
            "--theme-shell",
            "--once",
        ])
        .output()
        .unwrap();
    assert!(
        once.status.success(),
        "stderr: {}",
        String::from_utf8_lossy(&once.stderr)
    );
    let env: serde_json::Value = serde_json::from_slice(&once.stdout).unwrap();
    assert_eq!(env["ok"], true);
    assert!(env["data"]["url"]
        .as_str()
        .unwrap()
        .starts_with("http://127.0.0.1:"));

    // Live loopback HTTP + traversal + symlink + SSE reload.
    let mut child = Command::new(bin())
        .args([
            "serve",
            &format!("--source={}", src.display()),
            &format!("--dest={}", dst.display()),
            "--port=0",
            "--interval-ms=50",
            "--theme-shell",
        ])
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .spawn()
        .unwrap();

    let mut line = String::new();
    BufReader::new(child.stdout.take().unwrap())
        .read_line(&mut line)
        .unwrap();
    let started: serde_json::Value = serde_json::from_str(&line).unwrap();
    let url = started["data"]["url"].as_str().unwrap();
    let port: u16 = url
        .trim_start_matches("http://127.0.0.1:")
        .trim_end_matches('/')
        .parse()
        .unwrap();

    #[cfg(unix)]
    let _ = std::os::unix::fs::symlink(outside.join("secret.txt"), dst.join("link.txt"));

    let http_get = |path: &str| {
        let mut s = TcpStream::connect(("127.0.0.1", port)).unwrap();
        s.set_read_timeout(Some(Duration::from_secs(3))).unwrap();
        write!(
            s,
            "GET {path} HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n"
        )
        .unwrap();
        let mut resp = String::new();
        s.read_to_string(&mut resp).unwrap();
        resp
    };

    let home = http_get("/");
    assert!(home.starts_with("HTTP/1.1 200 OK"), "{home}");
    assert!(home.contains("X-Content-Type-Options: nosniff"), "{home}");
    assert!(home.contains("Content-Security-Policy:"), "{home}");
    assert!(home.contains("mt-header"), "{home}");

    for bad_path in ["/../secret.txt", "/%2e%2e/secret.txt"] {
        let resp = http_get(bad_path);
        assert!(resp.starts_with("HTTP/1.1 403"), "{bad_path}: {resp}");
        assert!(!resp.contains("TOPSECRET"), "{bad_path}: leaked secret");
    }
    #[cfg(unix)]
    {
        let resp = http_get("/link.txt");
        assert!(resp.starts_with("HTTP/1.1 403"), "/link.txt: {resp}");
        assert!(!resp.contains("TOPSECRET"), "/link.txt: leaked secret");
    }

    let mut sse = TcpStream::connect(("127.0.0.1", port)).unwrap();
    sse.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
    write!(sse, "GET /__mt_reload HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n").unwrap();
    let mut sse_buf = [0u8; 512];
    let n = sse.read(&mut sse_buf).unwrap();
    let head = String::from_utf8_lossy(&sse_buf[..n]);
    assert!(head.contains("text/event-stream"), "{head}");

    fs::write(
        src.join("index.md"),
        "---\ntitle: Home\n---\n# Home v2 updated\n",
    )
    .unwrap();
    let mut got_reload = head.contains("data: reload");
    let deadline = std::time::Instant::now() + Duration::from_secs(4);
    while !got_reload && std::time::Instant::now() < deadline {
        if let Ok(m) = sse.read(&mut sse_buf) {
            if m > 0 && String::from_utf8_lossy(&sse_buf[..m]).contains("data: reload") {
                got_reload = true;
            }
        }
    }
    let _ = child.kill();
    let _ = child.wait();
    assert!(got_reload, "expected SSE data: reload after file change");

    let _ = (
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(outside),
    );
}

#[test]
fn cli_reads_subscribe_and_tabs_sync_from_config_yml() {
    let (src, dst) = (tmp_dir("cfg-s"), tmp_dir("cfg-d"));
    fs::write(
        src.join("_config.yml"),
        "title: Site\nbaseurl: /docs\nmodootoday:\n  tabs_sync: true\n  subscribe: { action: \"https://forms.example.org/sub?a=1,2\", method: post, field: addr }\n",
    )
    .unwrap();
    fs::write(
        src.join("index.md"),
        "---\ntitle: Home\nsections:\n  - {c: tabs, name: t}\n  - {c: subscribe, name: s}\n---\n# Home\n\n## Tabs\n\nBody.\n\n## Sub\n\nJoin.\n",
    )
    .unwrap();
    let out = Command::new(bin())
        .args(["build", src.to_str().unwrap(), dst.to_str().unwrap()])
        .output()
        .unwrap();
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    let html = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(html.contains("data-tabs-sync=\"true\" data-tabs-scope=\"/docs\""));
    assert!(
        html.contains("action=\"https://forms.example.org/sub?a=1,2\"")
            && html.contains("name=\"addr\"")
    );
    let _ = (fs::remove_dir_all(src), fs::remove_dir_all(dst));
}
