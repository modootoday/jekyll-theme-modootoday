use std::fs;
use std::process::Command;
use std::time::{SystemTime, UNIX_EPOCH};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let ns = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-v218-cli-{label}-{ns}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn bin() -> &'static str {
    env!("CARGO_BIN_EXE_jekyll-modootoday")
}

#[test]
fn cli_parses_inline_webmcp_doc_feedback_and_open_in_from_config_yml() {
    let (src, dst) = (tmp_dir("in-s"), tmp_dir("in-d"));
    fs::write(
        src.join("_config.yml"),
        "title: Inline\nbaseurl: /docs\nmodootoday:\n\
         \x20 webmcp: true\n\
         \x20 subscribe: { action: \"https://forms.example.org/sub\", method: post }\n\
         \x20 doc_feedback: { repo: \"acme/docs\", labels: [docs, \"bug fix\"] }\n\
         \x20 page_actions: { open_in: [claude, gemini] }\n",
    )
    .unwrap();
    fs::write(
        src.join("index.md"),
        "---\ntitle: Home\nsections:\n  - {c: subscribe, name: s}\n---\n# Home\n\n## Sub\n\nJoin.\n",
    )
    .unwrap();
    let out = Command::new(bin())
        .args([
            "build",
            src.to_str().unwrap(),
            dst.to_str().unwrap(),
            "--theme-shell",
            "--site-url=https://docs.example",
        ])
        .output()
        .unwrap();
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    let html = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(html.contains("toolname=\"subscribe_updates\""));
    assert!(html.contains("https://github.com/acme/docs/issues/new?"));
    assert!(html.contains("labels=docs%2Cbug%20fix"));
    assert!(html.contains("https://claude.ai/new?q="));
    assert!(html.contains("https://www.google.com/search?udm=50&amp;q="));
    let _ = (fs::remove_dir_all(src), fs::remove_dir_all(dst));
}

#[test]
fn cli_parses_block_doc_feedback_url_and_open_in_lists_from_config_yml() {
    let (src, dst) = (tmp_dir("bk-s"), tmp_dir("bk-d"));
    fs::write(
        src.join("_config.yml"),
        "title: Block\nmodootoday:\n\
         \x20 doc_feedback:\n\
         \x20   url: https://fb.example.org/form # endpoint\n\
         \x20 page_actions:\n\
         \x20   open_in:\n\
         \x20     - chatgpt\n\
         \x20     - perplexity\n\
         \x20     - grok\n",
    )
    .unwrap();
    fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();
    let out = Command::new(bin())
        .args([
            "build",
            src.to_str().unwrap(),
            dst.to_str().unwrap(),
            "--theme-shell",
            "--site-url=https://docs.example",
        ])
        .output()
        .unwrap();
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    let html = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(html.contains("https://fb.example.org/form?helpful=yes&amp;page="));
    assert!(html.contains("https://chatgpt.com/?q="));
    assert!(html.contains("https://www.perplexity.ai/search?q="));
    assert!(html.contains("https://grok.com/?q="));
    let _ = (fs::remove_dir_all(src), fs::remove_dir_all(dst));
}

#[test]
fn cli_parses_inline_flow_with_trailing_comments() {
    let (src, dst) = (tmp_dir("v218-cmt-s"), tmp_dir("v218-cmt-d"));
    fs::write(
        src.join("_config.yml"),
        "title: Cmt\nmodootoday:\n  doc_feedback: { repo: acme/docs, labels: [docs] } # inline\n  page_actions:\n    open_in: [claude, grok] # providers\n",
    )
    .unwrap();
    fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();
    let out = Command::new(bin())
        .args([
            "build",
            src.to_str().unwrap(),
            dst.to_str().unwrap(),
            "--theme-shell",
            "--site-url=https://docs.example",
        ])
        .output()
        .unwrap();
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    let html = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(html.contains("github.com/acme/docs/issues/new"));
    assert!(html.contains("labels=docs"));
    assert!(html.contains("https://claude.ai/new?q=") && html.contains("https://grok.com/?q="));
    let _ = (fs::remove_dir_all(src), fs::remove_dir_all(dst));
}
