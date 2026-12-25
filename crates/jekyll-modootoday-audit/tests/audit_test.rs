use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_audit::audit_site;

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-audit-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

#[test]
fn audit_flags_broken_links_fragments_invalid_jsonld_and_missing_twins() {
    let site = tmp_dir("site");
    fs::write(
        site.join("index.html"),
        "<!doctype html><html><head>\
         <link rel=\"alternate\" type=\"text/markdown\" href=\"/missing.md\">\
         <script type=\"application/ld+json\">{bad json</script>\
         </head><body><h1 id=\"top\">Hi</h1>\
         <a href=\"#nope\">bad frag</a><a href=\"/ghost/\">missing page</a></body></html>",
    )
    .unwrap();

    let report = audit_site(&site).unwrap();
    assert_eq!(report.files_scanned, 1);
    assert!(report.errors >= 2);
    assert!(report.warnings >= 2);
    let rules: Vec<&str> = report.findings.iter().map(|f| f.rule.as_str()).collect();
    assert!(rules.contains(&"jsonld_invalid"));
    assert!(rules.contains(&"missing_twin"));
    assert!(rules.contains(&"missing_fragment"));
    assert!(rules.contains(&"broken_local_link"));
    let _ = fs::remove_dir_all(site);
}
