use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_audit::links::normalize_baseurl;
use jekyll_modootoday_audit::{audit_site, audit_site_with_config, AuditConfig};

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

#[test]
fn audit_strips_baseurl_for_local_links_and_twins_without_false_positives() {
    let site = tmp_dir("baseurl");
    fs::create_dir_all(site.join("docs/intro")).unwrap();
    fs::create_dir_all(site.join("guides")).unwrap();
    fs::create_dir_all(site.join("assets")).unwrap();
    fs::write(site.join("assets/main.css"), "body { color: inherit; }\n").unwrap();
    fs::write(site.join("index.md"), "# Home\n").unwrap();
    fs::write(site.join("docs/intro/index.md"), "# Intro\n").unwrap();
    fs::write(
        site.join("docs/intro/index.html"),
        "<html><body>ok</body></html>",
    )
    .unwrap();
    fs::write(
        site.join("guides/my page.html"),
        "<html><body>space</body></html>",
    )
    .unwrap();
    fs::write(
        site.join("index.html"),
        "<!doctype html><html><head>\
         <link rel=\"alternate\" type=\"text/markdown\" href=\"/jekyll-theme-modootoday/index.md\">\
         <link rel=\"stylesheet\" href=\"/jekyll-theme-modootoday/assets/main.css\">\
         </head><body>\
         <a href=\"/jekyll-theme-modootoday\">root no slash</a>\
         <a href=\"/jekyll-theme-modootoday/\">root slash</a>\
         <a href=\"/jekyll-theme-modootoday/docs/intro/?ref=nav#top\">intro</a>\
         <a href=\"/jekyll-theme-modootoday/guides/my%20page.html\">spaced</a>\
         </body></html>",
    )
    .unwrap();

    assert_eq!(
        normalize_baseurl("/jekyll-theme-modootoday/"),
        "/jekyll-theme-modootoday"
    );
    assert_eq!(normalize_baseurl("/"), "");
    assert_eq!(normalize_baseurl(""), "");

    let cfg = AuditConfig {
        site_dir: site.to_string_lossy().into_owned(),
        baseurl: "/jekyll-theme-modootoday/".to_owned(),
    };
    let report = audit_site_with_config(&cfg).unwrap();
    assert_eq!(report.files_scanned, 3);
    assert_eq!(report.errors, 0, "findings: {:?}", report.findings);
    assert_eq!(report.warnings, 0, "findings: {:?}", report.findings);
    let _ = fs::remove_dir_all(site);
}

#[test]
fn audit_still_catches_broken_links_and_missing_twins_with_baseurl() {
    let site = tmp_dir("baseurl-broken");
    fs::write(
        site.join("index.html"),
        "<!doctype html><html><head>\
         <link rel=\"alternate\" type=\"text/markdown\" href=\"/mt/absent.md\">\
         </head><body>\
         <a href=\"/mt/nowhere/\">missing</a>\
         <a href=\"/mt2/\">wrong prefix boundary</a>\
         <a href=\"#missing\">frag</a>\
         </body></html>",
    )
    .unwrap();

    let cfg = AuditConfig {
        site_dir: site.to_string_lossy().into_owned(),
        baseurl: "/mt/".to_owned(),
    };
    let report = audit_site_with_config(&cfg).unwrap();
    assert_eq!(report.errors, 1);
    assert_eq!(report.warnings, 4);
    let rules: Vec<&str> = report.findings.iter().map(|f| f.rule.as_str()).collect();
    assert!(rules.contains(&"missing_twin"));
    assert!(rules.contains(&"missing_fragment"));
    assert_eq!(
        rules.iter().filter(|r| **r == "broken_local_link").count(),
        3
    );
    let _ = fs::remove_dir_all(site);
}

#[test]
fn audit_supports_name_anchors_and_skips_external_and_special_schemes() {
    let site = tmp_dir("anchors-schemes");
    fs::write(
        site.join("index.html"),
        "<!doctype html><html><head>\
         <meta name=\"viewport\" content=\"width=device-width\">\
         <link rel=\"alternate\" type=\"text/markdown\" href=\"https://example.com/page.md\">\
         </head><body>\
         <a name=\"legacy-anchor\"></a>\
         <h2 id=\"my section\">Section</h2>\
         <a href=\"#legacy-anchor\">name ok</a>\
         <a href=\"#my%20section\">encoded id ok</a>\
         <a href=\"#viewport\">meta name must not satisfy anchor</a>\
         <a href=\"http://example.com/a\">http</a>\
         <a href=\"HTTPS://example.com/b\">https</a>\
         <a href=\"//cdn.example.com/c.js\">protocol-rel</a>\
         <a href=\"mailto:user@example.com\">mail</a>\
         <a href=\"tel:+15551234567\">tel</a>\
         <a href=\"javascript:void(0)\">js</a>\
         <a href=\"data:text/plain;base64,aGk=\">data</a>\
         </body></html>",
    )
    .unwrap();

    let report = audit_site(&site).unwrap();
    assert_eq!(report.errors, 0, "findings: {:?}", report.findings);
    assert_eq!(report.warnings, 1, "findings: {:?}", report.findings);
    assert_eq!(report.findings[0].rule, "missing_fragment");
    assert!(report.findings[0].message.contains("#viewport"));
    let _ = fs::remove_dir_all(site);
}

#[test]
fn audit_config_defaults_baseurl_and_collects_nested_subdirs_deterministically() {
    let site = tmp_dir("nested");
    for section in ["alpha", "beta", "gamma"] {
        let dir = site.join(section).join("sub");
        fs::create_dir_all(&dir).unwrap();
        fs::write(
            dir.join("index.html"),
            format!("<html><body><a href=\"/missing-{section}/\">x</a></body></html>"),
        )
        .unwrap();
    }
    let json = serde_json::json!({ "site_dir": site.to_string_lossy() }).to_string();
    let cfg: AuditConfig = serde_json::from_str(&json).unwrap();
    assert_eq!(cfg.baseurl, "");

    let r1 = audit_site_with_config(&cfg).unwrap();
    let r2 = audit_site_with_config(&cfg).unwrap();
    assert_eq!(r1.files_scanned, 3);
    assert_eq!(r1.warnings, 3);
    assert_eq!(r1, r2);
    let paths: Vec<&str> = r1.findings.iter().map(|f| f.path.as_str()).collect();
    assert_eq!(
        paths,
        vec![
            "alpha/sub/index.html",
            "beta/sub/index.html",
            "gamma/sub/index.html",
        ]
    );
    let _ = fs::remove_dir_all(site);
}

#[test]
fn audit_accepts_flat_html_files_for_trailing_slash_links() {
    let site = tmp_dir("flat-urls");
    fs::create_dir_all(site.join("docs")).unwrap();
    fs::write(site.join("docs/guide.html"), "<html><body>ok</body></html>").unwrap();
    fs::write(
        site.join("index.html"),
        "<!doctype html><html><body>\
         <a href=\"/docs/guide/\">slash</a>\
         <a href=\"/docs/guide\">stem</a>\
         <a href=\"/docs/guide.html\">exact</a>\
         </body></html>",
    )
    .unwrap();

    let report = audit_site(&site).unwrap();
    assert_eq!(report.files_scanned, 2);
    assert_eq!(report.errors, 0, "findings: {:?}", report.findings);
    assert_eq!(report.warnings, 0, "findings: {:?}", report.findings);
    let _ = fs::remove_dir_all(site);
}

#[test]
fn audit_accepts_jsonld_graph_documents() {
    let site = tmp_dir("jsonld-graph");
    fs::write(
        site.join("index.html"),
        "<!doctype html><html><head>\
         <script type=\"application/ld+json\">\
         {\"@context\":\"https://schema.org\",\"@graph\":[{\"@type\":\"WebSite\",\"name\":\"Ex\"}]}\
         </script></head><body>ok</body></html>",
    )
    .unwrap();

    let report = audit_site(&site).unwrap();
    assert_eq!(report.errors, 0, "findings: {:?}", report.findings);
    assert_eq!(report.warnings, 0, "findings: {:?}", report.findings);
    let _ = fs::remove_dir_all(site);
}
