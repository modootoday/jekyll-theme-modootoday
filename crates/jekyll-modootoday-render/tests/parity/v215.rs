use std::fs;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::BuildConfig;
use jekyll_modootoday_render::liquid_detect::has_dynamic_front_matter;
use jekyll_modootoday_render::{
    build_site, is_supported_component, parse_sections_yaml, render_page_sections, render_sections,
    SectionSpec,
};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-v215-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn base_cfg(src: &std::path::Path, dst: &std::path::Path, cache: &std::path::Path) -> BuildConfig {
    BuildConfig {
        source: src.display().to_string(),
        destination: dst.display().to_string(),
        site_url: "https://example.org".into(),
        baseurl: "/docs".into(),
        title: "Docs".into(),
        lang: "en".into(),
        chunk_size: 4,
        diff_cache: true,
        emit_twins: true,
        flat_urls: false,
        shard_depth: 0,
        emit_search: false,
        theme_shell: false,
        theme_root: None,
        css_dir: None,
        emit_feeds: false,
        emit_vectors: false,
        preset: String::new(),
        cache_dir: Some(cache.display().to_string()),
        llms_full_max_pages: 100,
        code_annotations: false,
        code_line_numbers: false,
        subscribe_action: None,
        subscribe_method: None,
        subscribe_field: None,
        tabs_sync: None,
        webmcp: false,
        doc_feedback_repo: None,
        doc_feedback_labels: Vec::new(),
        doc_feedback_url: None,
        open_in: Vec::new(),
    }
}

fn spec(c: &str, name: &str) -> SectionSpec {
    SectionSpec {
        component: Some(c.into()),
        name: Some(name.into()),
        ..SectionSpec::default()
    }
}

#[test]
fn extra_components_supported_and_fallback_guarded() {
    for c in ["filetree", "details", "quote", "cta", "timeline"] {
        assert!(is_supported_component(c), "missing {c}");
    }
    assert!(!has_dynamic_front_matter(
        "sections:\n  - {c: filetree, name: tree, collapse: true, open: true}\n"
    ));
    assert!(!has_dynamic_front_matter(
        "sections:\n  - {c: details, name: d, exclusive: grp}\n"
    ));
    assert!(has_dynamic_front_matter(
        "sections:\n  - {c: filetree, name: tree, visual: custom}\n"
    ));
    assert!(has_dynamic_front_matter(
        "sections:\n  - {c: filetree, name: tree, collapse: maybe}\n"
    ));
    assert_eq!(
        render_page_sections(
            "<h2 id=\"t\">T</h2>\n<p>x</p>",
            "sections: [{c: chart, name: t}]\n"
        ),
        "<h2 id=\"t\">T</h2>\n<p>x</p>"
    );
}

#[test]
fn filetree_aria_and_collapsible_details() {
    let body = "<h1 id=\"t\">Layout</h1>\n\
                <h2 id=\"tree\">Tree</h2>\n\
                <ul>\n<li>src\n<ul>\n<li><p>lib</p>\n<ul>\n<li>a.rs</li>\n</ul>\n</li>\n\
                <li>main.rs</li>\n</ul>\n</li>\n<li>README.md</li>\n</ul>";
    let plain = render_sections(body, &[spec("filetree", "tree")]);
    assert!(plain
        .contains("class=\"mt-section mt-c-filetree\" data-section=\"tree\" data-c=\"filetree\""));
    assert!(plain.contains("<ul aria-label=\"File tree\">"));
    assert!(!plain.contains("<details"));

    let mut closed = spec("filetree", "tree");
    closed.collapse = true;
    let html = render_sections(body, &[closed]);
    assert!(html.contains("<li><details><summary>src</summary><ul>"));
    assert!(html.contains("<li><details><summary>lib</summary><ul>"));
    assert!(html.contains("<li>a.rs</li>\n</ul>\n</details></li>"));
    assert!(html.contains("<li>main.rs</li>\n</ul>\n</details></li>"));
    assert!(html.contains("<li>README.md</li>"));

    let mut opened = spec("filetree", "tree");
    opened.collapse = true;
    opened.open = true;
    let open_html = render_sections(body, &[opened]);
    assert!(open_html.contains("<li><details open><summary>src</summary><ul>"));
    assert!(open_html.contains("<li><details open><summary>lib</summary><ul>"));

    let parsed = parse_sections_yaml(
        "sections:\n  - c: filetree\n    name: tree\n    collapse: true\n    open: false\n",
    )
    .unwrap();
    assert!(parsed[0].collapse && !parsed[0].open);
}

#[test]
fn details_quote_cta_and_timeline_match_liquid() {
    let det_body = "<h1 id=\"t\">FAQ</h1>\n<h2 id=\"d\">Details</h2>\n<p>Lead.</p>\n\
                    <h3 id=\"q1\">One?</h3>\n<p>A1.</p>\n<h3 id=\"q2\">Two?</h3>\n<p>A2.</p>";
    let mut det = spec("details", "det");
    det.exclusive = Some("shared-g".into());
    let det_html = render_sections(det_body, &[det]);
    assert!(det_html
        .contains("class=\"mt-section mt-c-details\" data-section=\"det\" data-c=\"details\""));
    assert!(det_html.contains("<details class=\"mt-details\" name=\"mt-x-shared-g\"><summary><h3 id=\"q1\">One?</h3></summary>\n<p>A1.</p></details>"));
    assert!(det_html.contains("<details class=\"mt-details\" name=\"mt-x-shared-g\"><summary><h3 id=\"q2\">Two?</h3></summary>\n<p>A2.</p></details>"));

    let quote_body = "<h1 id=\"t\">Voices</h1>\n<h2 id=\"q\">Quote</h2>\n\
                      <blockquote>\n<p>Simple beats clever.</p>\n<p>— Ada</p>\n</blockquote>\n\
                      <blockquote><p>Plain quote without attribution.</p></blockquote>";
    let q_html = render_sections(quote_body, &[spec("quote", "q")]);
    assert!(q_html.contains("<figure class=\"mt-quote\"><blockquote>\n<p>Simple beats clever.</p>\n</blockquote><figcaption>— Ada</figcaption></figure>"));
    assert!(q_html.contains("<blockquote><p>Plain quote without attribution.</p></blockquote>"));

    let cta_body = "<h1 id=\"t\">Start</h1>\n<h2 id=\"go\">Go</h2>\n\
                    <p>Mixed <a href=\"/a/\">link</a> text.</p>\n\
                    <p><a href=\"/start/\">Get started</a> <a href=\"/docs/\">Docs</a></p>";
    let cta_html = render_sections(cta_body, &[spec("cta", "go")]);
    assert!(cta_html
        .contains("class=\"mt-section mt-c-cta mt-cta\" data-section=\"go\" data-c=\"cta\""));
    assert!(cta_html.contains("\n<p>Mixed <a href=\"/a/\">link</a> text.</p>"));
    assert!(cta_html.contains("\n<p class=\"mt-actions\"><a href=\"/start/\">Get started</a> <a href=\"/docs/\">Docs</a></p>"));

    let cta_res = "<h1 id=\"t\">Try</h1>\n<h2 id=\"go\">Go</h2>\n<div data-mt-result><p><a href=\"/x/\">X</a></p></div>";
    assert!(!render_sections(cta_res, &[spec("cta", "go")]).contains(" mt-cta\""));

    let tl_body = "<h1 id=\"t\">Road</h1>\n<h2 id=\"tl\">Timeline</h2>\n<ol>\n<li>v1</li>\n<li>v2</li>\n</ol>";
    let tl_html = render_sections(tl_body, &[spec("timeline", "tl")]);
    assert!(tl_html
        .contains("class=\"mt-section mt-c-timeline\" data-section=\"tl\" data-c=\"timeline\""));
    assert!(tl_html.contains("<ol>\n<li>v1</li>\n<li>v2</li>\n</ol>"));
}

#[test]
fn shortlinks_emit_redirects_and_invalidate_warm_cache() {
    let src = tmp_dir("sl-src");
    let dst = tmp_dir("sl-dst");
    let cache = tmp_dir("sl-cache");
    fs::create_dir_all(src.join("_data")).unwrap();
    fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();
    fs::write(
        src.join("_data/shortlinks.yml"),
        "\"/guide/\": \"/s/abcd1234/\"\n\"/api/?v=1&k=2\": \"/s/api-v1/\"\n",
    )
    .unwrap();

    let cfg = base_cfg(&src, &dst, &cache);
    build_site(&cfg).unwrap();
    let stub = fs::read_to_string(dst.join("s/abcd1234/index.html")).unwrap();
    assert!(stub.contains("<meta name=\"robots\" content=\"noindex\">"));
    assert!(stub.contains("<link rel=\"canonical\" href=\"https://example.org/docs/guide/\">"));
    assert!(stub.contains("<meta http-equiv=\"refresh\" content=\"0; url=/docs/guide/\">"));
    assert!(
        stub.contains("This page has moved. <a href=\"/docs/guide/\">Continue to the new page</a>")
    );
    let escaped = fs::read_to_string(dst.join("s/api-v1/index.html")).unwrap();
    assert!(escaped.contains("href=\"/docs/api/?v=1&amp;k=2\""));

    // Warm run skips rewriting unchanged stub.
    let m1 = fs::metadata(dst.join("s/abcd1234/index.html"))
        .unwrap()
        .modified()
        .unwrap();
    std::thread::sleep(Duration::from_millis(20));
    build_site(&cfg).unwrap();
    assert_eq!(
        m1,
        fs::metadata(dst.join("s/abcd1234/index.html"))
            .unwrap()
            .modified()
            .unwrap()
    );

    // Updating _data/shortlinks.yml invalidates global_digest and emits the new stub.
    fs::write(
        src.join("_data/shortlinks.yml"),
        "\"/guide-v2/\": \"/s/abcd1234/\"\n\"/new/\": \"/s/new-page/\"\n",
    )
    .unwrap();
    let r3 = build_site(&cfg).unwrap();
    assert_eq!(r3.stats.cached_pages, 1);
    assert!(fs::read_to_string(dst.join("s/abcd1234/index.html"))
        .unwrap()
        .contains("/docs/guide-v2/"));
    assert!(dst.join("s/new-page/index.html").is_file());

    // Deleting a stub forces globals rebuild.
    fs::remove_file(dst.join("s/new-page/index.html")).unwrap();
    build_site(&cfg).unwrap();
    assert!(dst.join("s/new-page/index.html").is_file());

    let _ = (
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(cache),
    );
}

#[test]
fn shortlinks_reject_unsafe_urls_invalid_ids_and_symlinks() {
    let cases = [
        "\"//evil.example/\": \"/s/bad1/\"\n",
        "\"/docs/../secret/\": \"/s/bad2/\"\n",
        "\"/ok\\n/\": \"/s/bad3/\"\n",
        "\"/ok\\\\x/\": \"/s/bad4/\"\n",
        "\"javascript:alert(1)\": \"/s/bad5/\"\n",
        "\"/ok/\": \"/s/BAD/\"\n",
        "\"/ok/\": \"/s/a/\"\n",
        "\"/ok/\": \"/s/-dash/\"\n",
        "\"/a/\": \"/s/dup-id/\"\n\"/b/\": \"/s/dup-id/\"\n",
    ];
    for (i, content) in cases.iter().enumerate() {
        let src = tmp_dir(&format!("bad-{i}-src"));
        let dst = tmp_dir(&format!("bad-{i}-dst"));
        let cache = tmp_dir(&format!("bad-{i}-cache"));
        fs::create_dir_all(src.join("_data")).unwrap();
        fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();
        fs::write(src.join("_data/shortlinks.yml"), content).unwrap();
        assert!(
            build_site(&base_cfg(&src, &dst, &cache)).is_err(),
            "accepted {content:?}"
        );
        let _ = (
            fs::remove_dir_all(src),
            fs::remove_dir_all(dst),
            fs::remove_dir_all(cache),
        );
    }

    #[cfg(unix)]
    {
        let src = tmp_dir("sym-src");
        let dst = tmp_dir("sym-dst");
        let cache = tmp_dir("sym-cache");
        let outside = tmp_dir("sym-out");
        let ext = outside.join("shortlinks.yml");
        fs::write(&ext, "\"/ok/\": \"/s/ok12/\"\n").unwrap();
        fs::create_dir_all(src.join("_data")).unwrap();
        fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();
        std::os::unix::fs::symlink(&ext, src.join("_data/shortlinks.yml")).unwrap();
        assert!(build_site(&base_cfg(&src, &dst, &cache)).is_err());
        let _ = (
            fs::remove_dir_all(src),
            fs::remove_dir_all(dst),
            fs::remove_dir_all(cache),
            fs::remove_dir_all(outside),
        );
    }
}
