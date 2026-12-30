use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::BuildConfig;
use jekyll_modootoday_render::build_site;
use jekyll_modootoday_render::liquid_detect::has_dynamic_front_matter;

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-wire-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn cfg_for(src: &std::path::Path, dst: &std::path::Path, cache: &std::path::Path) -> BuildConfig {
    BuildConfig {
        source: src.display().to_string(),
        destination: dst.display().to_string(),
        site_url: "https://docs.example".into(),
        baseurl: String::new(),
        title: "Docs".into(),
        lang: "en".into(),
        chunk_size: 4,
        diff_cache: true,
        emit_twins: true,
        flat_urls: false,
        shard_depth: 0,
        emit_search: true,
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

fn cleanup(dirs: [&std::path::Path; 3]) {
    for d in dirs {
        let _ = fs::remove_dir_all(d);
    }
}

#[test]
fn image_dims_injects_attrs_handles_baseurl_and_invalidates_cache() {
    let (src, dst, cache) = (tmp_dir("id-src"), tmp_dir("id-dst"), tmp_dir("id-cache"));
    fs::create_dir_all(src.join("_data")).unwrap();
    fs::write(
        src.join("_data/image_dims.yml"),
        "\"/assets/hero.png\": {w: 1200, h: 630}\n\"/assets/icon.svg\": {w: 24, h: 24}\n",
    )
    .unwrap();
    fs::write(
        src.join("index.md"),
        "---\ntitle: Home\n---\n# Home\n\n![Hero](/sub/assets/hero.png)\n\nText ![Icon](/sub/assets/icon.svg) inline.\n",
    )
    .unwrap();

    let mut cfg = cfg_for(&src, &dst, &cache);
    cfg.baseurl = "/sub/".into();

    let r1 = build_site(&cfg).unwrap();
    assert_eq!((r1.stats.rendered_pages, r1.stats.cached_pages), (1, 0));
    let html1 = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(
        html1.contains("width=\"1200\" height=\"630\" decoding=\"async\""),
        "missing hero dims in: {html1}"
    );
    assert!(
        html1.contains("width=\"24\" height=\"24\" decoding=\"async\""),
        "missing inline icon dims in: {html1}"
    );

    // Warm run hits cache when _data/image_dims.yml is unchanged.
    let r2 = build_site(&cfg).unwrap();
    assert_eq!((r2.stats.rendered_pages, r2.stats.cached_pages), (0, 1));

    // Updating _data/image_dims.yml invalidates cache and rewrites dims.
    fs::write(
        src.join("_data/image_dims.yml"),
        "\"/assets/hero.png\": {w: 800, h: 400}\n\"/assets/icon.svg\": {w: 32, h: 32}\n",
    )
    .unwrap();
    let r3 = build_site(&cfg).unwrap();
    assert_eq!((r3.stats.rendered_pages, r3.stats.cached_pages), (1, 0));
    let html3 = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(html3.contains("width=\"800\" height=\"400\" decoding=\"async\""));
    assert!(html3.contains("width=\"32\" height=\"32\" decoding=\"async\""));

    // Removing _data/image_dims.yml also invalidates cache and strips injected dims.
    fs::remove_file(src.join("_data/image_dims.yml")).unwrap();
    let r4 = build_site(&cfg).unwrap();
    assert_eq!((r4.stats.rendered_pages, r4.stats.cached_pages), (1, 0));
    let html4 = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(!html4.contains("width=\"800\""));
    assert!(!html4.contains("decoding=\"async\""));

    cleanup([&src, &dst, &cache]);
}

#[cfg(unix)]
#[test]
fn image_dims_rejects_symlink_file_and_dir() {
    let (src, dst, cache) = (tmp_dir("sl-src"), tmp_dir("sl-dst"), tmp_dir("sl-cache"));
    let target = src.join("outside.yml");
    fs::write(&target, "\"/a.png\": {w: 10, h: 10}\n").unwrap();
    fs::create_dir_all(src.join("_data")).unwrap();
    std::os::unix::fs::symlink(&target, src.join("_data/image_dims.yml")).unwrap();
    fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();

    let cfg = cfg_for(&src, &dst, &cache);
    let err = build_site(&cfg).unwrap_err();
    assert_eq!(err.code(), "symlink_rejected");

    cleanup([&src, &dst, &cache]);
}

#[test]
fn dynamic_front_matter_allows_only_native_sections() {
    assert!(!has_dynamic_front_matter(
        "title: Ok\nsections:\n  - plain\n  - c: callout\n    name: n\n  - c: cards\n    name: c\n    cols: 3\n    badge: bottom\n  - c: steps\n    name: s\n  - c: faq\n    name: q\n    exclusive: true\n"
    ));
    assert!(!has_dynamic_front_matter(
        "sections: [{c: features, name: f}, intro]\n"
    ));
    assert!(!has_dynamic_front_matter("sections: []\n"));
    assert!(!has_dynamic_front_matter(
        "sections: [{c: tabs, name: t}]\n"
    ));
    assert!(has_dynamic_front_matter(
        "sections: [{c: chart, name: c}]\n"
    ));
    assert!(has_dynamic_front_matter(
        "sections: [{c: callout, name: n, visual: custom}]\n"
    ));
    assert!(has_dynamic_front_matter(
        "sections:\n  - name: s\n    script: demo\n"
    ));
    assert!(has_dynamic_front_matter(
        "sections:\n  - name: s\n    decor: wave\n"
    ));
    assert!(has_dynamic_front_matter(
        "sections:\n  - name: s\n    filter: true\n"
    ));
    assert!(has_dynamic_front_matter(
        "sections:\n  - name: s\n    print: false\n"
    ));
    assert!(has_dynamic_front_matter(
        "hero:\n  title: Hi\nsections: [{c: steps, name: s}]\n"
    ));
    assert!(has_dynamic_front_matter(
        "print: true\nsections: [{c: faq, name: q}]\n"
    ));
    assert!(has_dynamic_front_matter(
        "sections:\n  - name: s\n    cols: nope\n"
    ));
}

#[test]
fn build_site_renders_native_sections_and_falls_back_on_unsupported() {
    let (src, dst, cache) = (tmp_dir("sec-src"), tmp_dir("sec-dst"), tmp_dir("sec-cache"));
    fs::write(
        src.join("native.md"),
        "---\ntitle: Native\nlayout: doc\nsections:\n  - c: callout\n    name: note\n  - c: features\n    name: feat\n    cols: 2\n  - c: steps\n    name: install\n  - c: faq\n    name: faq\n    exclusive: true\n---\n# Guide\n\nLead line.\n\n## Note\n\n> [!NOTE]\n> Keep it strict.\n\n## Features\n\n- **Fast** — sub-ms builds\n\n## Steps\n\n1. Install\n2. Build\n\n## FAQ\n\n### Fast?\n\nYes.\n",
    )
    .unwrap();
    fs::write(
        src.join("chart.md"),
        "---\ntitle: Chart\nlayout: doc\nsections:\n  - c: chart\n    name: data\n---\n# Chart\n\n## Data\n\nBody.\n",
    )
    .unwrap();
    fs::write(
        src.join("visual.md"),
        "---\ntitle: Visual\nlayout: doc\nsections:\n  - c: callout\n    name: top\n    visual: hero_art\n---\n# Visual\n\n## Top\n\nBody.\n",
    )
    .unwrap();

    let cfg = cfg_for(&src, &dst, &cache);
    let report = build_site(&cfg).unwrap();
    assert_eq!(report.fallback_paths, vec!["chart.md", "visual.md"]);
    assert_eq!(report.stats.rendered_pages, 1);
    assert_eq!(report.stats.fallback_pages, 2);

    let html = fs::read_to_string(dst.join("native/index.html")).unwrap();
    assert!(html.contains("<section class=\"mt-hero\">"));
    assert!(html.contains("<p class=\"mt-hero-lead\">Lead line.</p>"));
    assert!(
        html.contains("class=\"mt-section mt-c-callout\" data-section=\"note\" data-c=\"callout\"")
    );
    assert!(html.contains("mt-callout-note"));
    assert!(html.contains(
        "class=\"mt-section mt-c-features mt-cols-2\" data-section=\"feat\" data-c=\"features\""
    ));
    assert!(html.contains("<li><strong>Fast</strong> sub-ms builds</li>"));
    assert!(
        html.contains("class=\"mt-section mt-c-steps\" data-section=\"install\" data-c=\"steps\"")
    );
    assert!(html.contains("class=\"mt-section mt-c-faq\" data-section=\"faq\" data-c=\"faq\""));
    assert!(html.contains("<details class=\"mt-details\" name=\"mt-x-faq\"><summary><h3 id=\"fast\">Fast?</h3></summary>"));
    assert!(!dst.join("chart/index.html").exists());
    assert!(!dst.join("visual/index.html").exists());

    cleanup([&src, &dst, &cache]);
}
