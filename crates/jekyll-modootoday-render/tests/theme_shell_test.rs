use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::BuildConfig;
use jekyll_modootoday_render::build_site;

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-tshell-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn no_inline_scripts(html: &str) -> bool {
    let mut rest = html;
    while let Some(pos) = rest.find("<script") {
        let after = &rest[pos..];
        let end = after.find('>').unwrap_or(after.len());
        if !after[..end].contains("src=") {
            return false;
        }
        rest = &after[end..];
    }
    true
}

#[test]
fn theme_shell_emits_full_strict_csp_chrome_and_invalidates_preset() {
    let (src, dst, cache) = (tmp_dir("src"), tmp_dir("dst"), tmp_dir("cache"));
    fs::create_dir_all(src.join("guide")).unwrap();
    fs::write(
        src.join("index.md"),
        "---\ntitle: \"Home <1>\"\ndescription: \"Desc\"\n---\n# Home\n\n## OnlyOne\n",
    )
    .unwrap();
    fs::write(
        src.join("guide/index.md"),
        "---\ntitle: \"Guide\"\n---\n# Guide\n\n## First\n\n### Second\n",
    )
    .unwrap();
    fs::write(
        src.join("guide/setup.md"),
        "---\ntitle: \"Setup\"\n---\n# Setup\n\n## Step One\n\n## Step Two\n",
    )
    .unwrap();

    let mut cfg = BuildConfig {
        source: src.display().to_string(),
        destination: dst.display().to_string(),
        site_url: "https://docs.example".into(),
        baseurl: "/docs/".into(),
        title: "My Site".into(),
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
    };

    // Bare shell remains default.
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 3);
    let bare = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(bare.contains("<main class=\"mt-prose\">") && !bare.contains("mt-header"));

    // Full theme_shell with allowlisted preset.
    cfg.theme_shell = true;
    cfg.preset = "editorial".into();
    let themed = build_site(&cfg).unwrap();
    assert_eq!(
        (themed.stats.rendered_pages, themed.stats.cached_pages),
        (3, 0)
    );

    let root = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(!root.contains("data-theme=\"light\"") && root.contains("data-preset=\"editorial\""));
    assert!(
        root.contains("aria-pressed=\"false\"") && root.contains("class=\"mt-doc-main mt-main\"")
    );
    assert!(root.contains("/docs/assets/css/modootoday/presets/editorial.css"));
    assert!(root.contains("/docs/assets/css/modootoday/docs/doc.css"));
    assert!(root.contains("/docs/assets/css/modootoday/chrome/search.css"));
    assert!(root.contains("/docs/assets/css/modootoday/chrome/doc-nav.css"));
    assert!(root.contains("/docs/assets/css/modootoday/content/inline.css"));
    assert!(root.contains("/docs/assets/css/modootoday/chrome/footer.css"));
    assert!(root.contains("/docs/assets/css/modootoday/data/table.css"));
    assert!(root.contains("rel=\"canonical\" href=\"https://docs.example/docs/\""));
    assert!(root.contains("<search class=\"mt-search\" data-index=\"/docs/search.json\""));
    assert!(root.contains("id=\"mt-search-results\""));
    assert!(root.contains("/docs/assets/js/modootoday/chrome/theme-init.js"));
    assert!(
        root.contains("type=\"module\" src=\"/docs/assets/js/modootoday/chrome/theme-toggle.js\"")
    );
    assert!(
        root.contains("type=\"module\" src=\"/docs/assets/js/modootoday/chrome/search-keys.js\"")
    );
    assert!(
        root.contains("type=\"module\" src=\"/docs/assets/js/modootoday/content/code-copy.js\"")
    );
    assert!(dst.join("search.html").is_file() && dst.join("404.html").is_file());
    assert!(root.contains("class=\"mt-theme-toggle\""));
    assert!(
        root.contains("<aside class=\"mt-sidebar\">") && root.contains("aria-current=\"page\"")
    );
    assert!(
        !root.contains("<aside class=\"mt-toc\""),
        "single h2 must omit TOC"
    );
    assert!(
        !root.contains("<nav class=\"mt-breadcrumb\""),
        "root must omit breadcrumb"
    );
    assert!(root.contains("<nav class=\"mt-pagination\"") && root.contains("rel=\"next\""));
    assert!(root.contains("<footer class=\"mt-footer\"") && root.contains("/docs/llms.txt"));
    assert!(root.contains("Home &lt;1&gt;"));
    assert!(no_inline_scripts(&root) && !root.contains("style="));

    let setup = fs::read_to_string(dst.join("guide/setup/index.html")).unwrap();
    assert!(
        setup.contains("<aside class=\"mt-toc\""),
        "2 headings must emit TOC"
    );
    assert!(setup.contains("href=\"#step-one\"") && setup.contains("href=\"#step-two\""));
    assert!(setup.contains("<nav class=\"mt-breadcrumb\""));
    assert!(setup.contains("rel=\"prev\"") && setup.contains("href=\"/docs/guide/\""));
    assert!(no_inline_scripts(&setup) && !setup.contains("style="));

    // Unknown preset invalidates cache and omits data-preset / preset CSS link.
    cfg.preset = "not-a-preset".into();
    let r2 = build_site(&cfg).unwrap();
    assert_eq!((r2.stats.rendered_pages, r2.stats.cached_pages), (3, 0));
    let unknown = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(!unknown.contains("data-preset=") && !unknown.contains("/presets/"));

    // Warm run reuses cache cleanly.
    assert_eq!(build_site(&cfg).unwrap().stats.cached_pages, 3);

    let _ = (
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(cache),
    );
}
