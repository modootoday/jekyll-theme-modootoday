use std::collections::HashSet;
use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_audit::jsonld::check_jsonld;
use jekyll_modootoday_audit::links::extract_ids;
use jekyll_modootoday_audit::{
    audit_site, audit_site_with_config, check_a11y, check_css, check_freshness_at,
    check_llms_budget, collect_defined_css_vars, render_sarif, AuditConfig,
};
use jekyll_modootoday_core::{AuditFinding, AuditReport};
use serde_json::Value;

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-audit-v211-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

#[test]
fn assets_src_top_utf8_percent_and_comment_script_skipping() {
    let site = tmp_dir("assets-src");
    fs::create_dir_all(site.join("assets")).unwrap();
    fs::write(site.join("assets/ok.js"), "console.log(1);").unwrap();
    fs::write(site.join("assets/ok.png"), b"png").unwrap();
    fs::write(site.join("한글.html"), "<html><body>ok</body></html>").unwrap();
    fs::write(
        site.join("index.html"),
        "<!doctype html><html><head>\
         <link rel=\"stylesheet\" href=\"/assets/missing.css\">\
         <script src=\"/assets/ok.js\"></script>\
         <script src=\"/assets/missing.js\"></script>\
         <script>var s = '<div id=\"fake\"></div><a href=\"/nope/\">x</a>';</script>\
         <style>.x::before { content: '<h2 id=\"in-style\">'; }</style>\
         </head><body>\
         <!-- <div id=\"in-comment\"></div><img src=\"/assets/ignored.png\"> -->\
         <img src=\"/assets/ok.png\" alt=\"ok\">\
         <img src=\"/assets/missing.png\" alt=\"missing\">\
         <a href=\"#top\">top</a>\
         <a href=\"#fake\">fake script id</a>\
         <a href=\"#in-style\">fake style id</a>\
         <a href=\"#in-comment\">fake comment id</a>\
         <a href=\"/%ED%95%9C%EA%B8%80.html\">korean</a>\
         </body></html>",
    )
    .unwrap();

    let ids = extract_ids(&fs::read_to_string(site.join("index.html")).unwrap());
    assert!(!ids.contains("fake"));
    assert!(!ids.contains("in-style"));
    assert!(!ids.contains("in-comment"));

    let report = audit_site(&site).unwrap();
    let msgs: Vec<&str> = report.findings.iter().map(|f| f.message.as_str()).collect();
    assert!(msgs.contains(&"target not found: /assets/missing.css"));
    assert!(msgs.contains(&"target not found: /assets/missing.js"));
    assert!(msgs.contains(&"target not found: /assets/missing.png"));
    assert!(msgs.contains(&"missing fragment target #fake"));
    assert!(msgs.contains(&"missing fragment target #in-style"));
    assert!(msgs.contains(&"missing fragment target #in-comment"));
    assert!(!msgs.iter().any(|m| m.contains("#top")));
    assert!(!msgs.iter().any(|m| m.contains("ignored.png")));
    assert!(!msgs.iter().any(|m| m.contains("한글")));
    let _ = fs::remove_dir_all(site);
}

#[test]
fn cross_page_fragments_with_and_without_baseurl() {
    let site = tmp_dir("cross-frag");
    fs::create_dir_all(site.join("docs")).unwrap();
    fs::write(
        site.join("docs/guide.html"),
        "<html><body><h2 id=\"install\">Install</h2></body></html>",
    )
    .unwrap();
    fs::write(
        site.join("index.html"),
        "<html><body>\
         <a href=\"/mt/docs/guide/#install\">ok</a>\
         <a href=\"/mt/docs/guide/#top\">top ok</a>\
         <a href=\"/mt/docs/guide#nope\">bad</a>\
         </body></html>",
    )
    .unwrap();

    let report = audit_site_with_config(&AuditConfig {
        site_dir: site.to_string_lossy().into_owned(),
        baseurl: "/mt".to_owned(),
    })
    .unwrap();
    assert_eq!(report.errors, 0, "findings: {:?}", report.findings);
    assert_eq!(report.warnings, 1, "findings: {:?}", report.findings);
    assert_eq!(report.findings[0].rule, "missing_fragment");
    assert!(report.findings[0].message.contains("/docs/guide#nope"));
    let _ = fs::remove_dir_all(site);
}

#[test]
fn jsonld_case_quotes_context_graph_ids_and_urls() {
    let valid_html = "<!-- <script type=\"application/ld+json\">{bad</script> -->\
        <SCRIPT data-k=\"1\" TYPE='application/ld+json'>\
        {\"@context\":[\"https://schema.org/\"],\"@graph\":[\
          {\"@id\":\"https://example.com/#org\",\"@type\":\"Organization\",\"url\":\"https://example.com/\"},\
          {\"@id\":\"https://example.com/#site\",\"@type\":\"WebSite\",\"sameAs\":[\"https://example.org/a\"]}\
        ]}</SCRIPT>";
    assert!(check_jsonld("index.html", valid_html).is_empty());

    let bad_html = "<script type=application/ld+json>\
        {\"@context\":\"https://example.org/ctx\",\"@graph\":[\
          {\"@id\":\"https://example.com/#dup\",\"@type\":\"Thing\",\"url\":\"/rel\"},\
          {\"@id\":\"https://example.com/#dup\",\"@type\":\"Thing\",\"logo\":\"/logo.png\"}\
        ]}</script>";
    let rules: Vec<String> = check_jsonld("index.html", bad_html)
        .into_iter()
        .map(|f| f.rule)
        .collect();
    assert!(rules.contains(&"jsonld_invalid_context".to_owned()));
    assert!(rules.contains(&"jsonld_duplicate_id".to_owned()));
    assert_eq!(
        rules.iter().filter(|r| *r == "jsonld_relative_url").count(),
        2
    );
}

#[test]
fn css_checks_run_across_site_stylesheets() {
    let site = tmp_dir("css");
    fs::create_dir_all(site.join("assets/css")).unwrap();
    fs::write(
        site.join("assets/css/tokens.css"),
        ":root { --mt-accent: #0055ff; }\n/* @use 'ignored'; */\n",
    )
    .unwrap();
    fs::write(
        site.join("assets/css/app.css"),
        "@use 'sass:math';\n\
         @supports selector(:has(a)) { .x { color: red; } }\n\
         a { color: var(--mt-accent); background: var(--mt-fallback, #fff); border-color: var(--mt-undef); }\n",
    )
    .unwrap();
    fs::write(site.join("index.html"), "<html><body>ok</body></html>").unwrap();

    let report = audit_site(&site).unwrap();
    let rules: Vec<&str> = report.findings.iter().map(|f| f.rule.as_str()).collect();
    assert!(rules.contains(&"css_sass_leak"));
    assert!(rules.contains(&"css_supports_selector"));
    assert!(rules.contains(&"css_undefined_var"));
    assert_eq!(rules.len(), 3, "findings: {:?}", report.findings);

    let mut vars = HashSet::new();
    collect_defined_css_vars(":root{--mt-a:1;}", &mut vars);
    assert!(check_css("x.css", "p{color:var(--mt-a);}", &vars).is_empty());
    let _ = fs::remove_dir_all(site);
}

#[test]
fn a11y_checks_catch_missing_alt_dup_id_multi_h1_and_doc_endnote() {
    let html = "<html><body>\
        <h1 id=\"t\">One</h1><h1 id=\"t\">Two</h1>\
        <img src=\"/a.png\"><img src=\"/b.png\" alt=\"\"><img src=\"/c.png\" alt>\
        <li role=\"doc-endnote\">old</li>\
        <!-- <img src=\"/ignored.png\"> -->\
        </body></html>";
    let rules: Vec<String> = check_a11y("index.html", html)
        .into_iter()
        .map(|f| f.rule)
        .collect();
    assert_eq!(
        rules
            .iter()
            .filter(|r| *r == "a11y_img_missing_alt")
            .count(),
        1
    );
    assert!(rules.contains(&"a11y_multiple_h1".to_owned()));
    assert!(rules.contains(&"a11y_duplicate_id".to_owned()));
    assert!(rules.contains(&"a11y_deprecated_role".to_owned()));
}

#[test]
fn llms_budget_and_freshness_checks() {
    let site = tmp_dir("llms-fresh");
    fs::write(site.join("llms.txt"), "abcdefgh").unwrap(); // 8 ASCII -> 2 tokens
    fs::write(site.join("llms-full.txt"), "가나다").unwrap(); // 3 non-ASCII -> 2 tokens
    assert!(check_llms_budget(&site, 2).unwrap().is_empty());
    let over = check_llms_budget(&site, 1).unwrap();
    assert_eq!(over.len(), 2);
    assert!(over.iter().all(|f| f.rule == "llms_budget_exceeded"));

    fs::create_dir_all(site.join("versions/v1")).unwrap();
    fs::write(
        site.join("old.md"),
        "---\ntitle: Old\nlast_modified_at: 2025-01-01\n---\nbody\n",
    )
    .unwrap();
    fs::write(
        site.join("fresh.md"),
        "---\ntitle: Fresh\nlast_modified_at: 2026-12-01\n---\nbody\n",
    )
    .unwrap();
    fs::write(
        site.join("archived.md"),
        "---\nstatus: archived\nlast_modified_at: 2020-01-01\n---\n",
    )
    .unwrap();
    fs::write(
        site.join("versions/v1/old.md"),
        "---\nlast_modified_at: 2020-01-01\n---\n",
    )
    .unwrap();
    fs::write(
        site.join("page.html"),
        "<script type=\"application/ld+json\">{\"dateModified\":\"2025-06-01T00:00:00Z\"}</script>",
    )
    .unwrap();

    let stale = check_freshness_at(&site, 180, "2026-12-26").unwrap();
    let paths: Vec<&str> = stale.iter().map(|f| f.path.as_str()).collect();
    assert_eq!(paths, vec!["old.md", "page.html"]);
    assert!(stale.iter().all(|f| f.rule == "stale_content"));
    let _ = fs::remove_dir_all(site);
}

#[test]
fn render_sarif_emits_valid_sarif_2_1_0() {
    let report = AuditReport {
        files_scanned: 2,
        errors: 1,
        warnings: 1,
        findings: vec![
            AuditFinding {
                severity: "warning".to_owned(),
                rule: "broken_local_link".to_owned(),
                path: "/docs/a.html".to_owned(),
                message: "target not found: /x".to_owned(),
            },
            AuditFinding {
                severity: "error".to_owned(),
                rule: "missing_twin".to_owned(),
                path: "docs\\b.html".to_owned(),
                message: "missing markdown twin: /b.md".to_owned(),
            },
        ],
    };
    let raw = render_sarif(&report);
    let val: Value = serde_json::from_str(&raw).unwrap();
    assert_eq!(val["version"], "2.1.0");
    assert_eq!(
        val["$schema"],
        "https://json.schemastore.org/sarif-2.1.0.json"
    );
    let run = &val["runs"][0];
    assert_eq!(run["tool"]["driver"]["name"], "jekyll-modootoday-audit");
    assert_eq!(run["tool"]["driver"]["rules"].as_array().unwrap().len(), 2);
    let results = run["results"].as_array().unwrap();
    assert_eq!(results.len(), 2);
    assert_eq!(results[0]["level"], "warning");
    assert_eq!(
        results[0]["locations"][0]["physicalLocation"]["artifactLocation"]["uri"],
        "docs/a.html"
    );
    assert_eq!(results[1]["level"], "error");
    assert_eq!(
        results[1]["locations"][0]["physicalLocation"]["artifactLocation"]["uri"],
        "docs/b.html"
    );
}
