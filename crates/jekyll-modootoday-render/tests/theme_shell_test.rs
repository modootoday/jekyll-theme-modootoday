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

#[test]
fn theme_shell_emits_strict_csp_chrome_and_invalidates_cache_on_toggle() {
    let (src, dst, cache) = (tmp_dir("src"), tmp_dir("dst"), tmp_dir("cache"));
    fs::write(
        src.join("index.md"),
        "---\ntitle: \"Guide <1>\"\ndescription: \"Desc\"\n---\n# Hello\n",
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
        cache_dir: Some(cache.display().to_string()),
        llms_full_max_pages: 100,
    };

    // Bare shell remains default.
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 1);
    let bare = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(bare.contains("<main class=\"mt-prose\">"));
    assert!(!bare.contains("mt-header"));

    // Enabling theme_shell invalidates cache and emits strict-CSP chrome.
    cfg.theme_shell = true;
    let themed_build = build_site(&cfg).unwrap();
    assert_eq!(themed_build.stats.rendered_pages, 1);
    assert_eq!(themed_build.stats.cached_pages, 0);
    let html = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(html.contains("data-theme=\"light\""), "{html}");
    assert!(html.contains("/docs/assets/css/modootoday.css"), "{html}");
    assert!(
        html.contains("/docs/assets/css/modootoday/content/code.css"),
        "{html}"
    );
    assert!(html.contains("<header class=\"mt-header\">"), "{html}");
    assert!(html.contains("class=\"mt-search\""), "{html}");
    assert!(
        html.contains("<main id=\"mt-content\" class=\"mt-doc-main\"><article class=\"mt-doc"),
        "{html}"
    );
    assert!(html.contains("href=\"/docs/index.md\""), "{html}");
    assert!(html.contains("Guide &lt;1&gt;"), "{html}");
    assert!(!html.contains("<script"), "{html}");
    assert!(!html.contains("style="), "{html}");

    // Warm run reuses cache when theme_shell is unchanged.
    assert_eq!(build_site(&cfg).unwrap().stats.cached_pages, 1);

    let _ = (
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(cache),
    );
}
