use std::fs;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::BuildConfig;
use jekyll_modootoday_render::assets::copy_theme_and_site_assets;
use jekyll_modootoday_render::build_site;

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-standalone-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

#[test]
fn copy_theme_and_site_assets_precedence_symlinks_and_warm_skip() {
    let theme = tmp_dir("theme");
    let src = tmp_dir("src");
    let dst = tmp_dir("dst");
    let outside = tmp_dir("outside");
    let secret = outside.join("secret.txt");
    fs::write(&secret, "secret").unwrap();

    fs::create_dir_all(theme.join("assets/css")).unwrap();
    fs::write(theme.join("assets/css/theme.css"), "/* theme */").unwrap();
    fs::write(theme.join("assets/css/override.css"), "/* theme-base */").unwrap();

    fs::create_dir_all(src.join("assets/css")).unwrap();
    fs::write(src.join("assets/css/override.css"), "/* site-wins */").unwrap();
    fs::write(src.join("assets/app.js"), "/* site */").unwrap();

    #[cfg(unix)]
    {
        let _ = std::os::unix::fs::symlink(&secret, theme.join("assets/css/leak.css"));
        let _ = std::os::unix::fs::symlink(&outside, src.join("assets/linked_dir"));
    }

    // Cold copy: theme.css + override.css (site) + app.js = 3 files.
    let copied = copy_theme_and_site_assets(Some(&theme), &src, &dst).unwrap();
    assert_eq!(copied, 3);
    assert_eq!(
        fs::read_to_string(dst.join("assets/css/theme.css")).unwrap(),
        "/* theme */"
    );
    assert_eq!(
        fs::read_to_string(dst.join("assets/css/override.css")).unwrap(),
        "/* site-wins */"
    );
    assert_eq!(
        fs::read_to_string(dst.join("assets/app.js")).unwrap(),
        "/* site */"
    );
    assert!(!dst.join("assets/css/leak.css").exists());
    assert!(!dst.join("assets/linked_dir").exists());

    // Warm copy must copy 0 files even with site overrides present.
    assert_eq!(
        copy_theme_and_site_assets(Some(&theme), &src, &dst).unwrap(),
        0
    );

    // Changing a site asset content length triggers exactly 1 copy.
    fs::write(src.join("assets/app.js"), "/* site-updated */").unwrap();
    assert_eq!(
        copy_theme_and_site_assets(Some(&theme), &src, &dst).unwrap(),
        1
    );
    assert_eq!(
        fs::read_to_string(dst.join("assets/app.js")).unwrap(),
        "/* site-updated */"
    );

    let _ = (
        fs::remove_dir_all(theme),
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(outside),
    );
}

#[test]
fn emit_feeds_pipeline_warm_skip_and_digest_invalidation() {
    let theme = tmp_dir("ftheme");
    let src = tmp_dir("fsrc");
    let dst = tmp_dir("fdst");
    let cache = tmp_dir("fcache");

    fs::create_dir_all(theme.join("assets/css/modootoday")).unwrap();
    fs::write(theme.join("assets/css/modootoday/base.css"), "body{}").unwrap();
    fs::write(
        src.join("index.md"),
        "---\ntitle: \"Home\"\ndescription: \"Welcome\"\n---\n# Home\n",
    )
    .unwrap();

    let mut cfg = BuildConfig {
        source: src.display().to_string(),
        destination: dst.display().to_string(),
        site_url: "https://example.org".into(),
        baseurl: "/docs".into(),
        title: "Standalone".into(),
        lang: "en".into(),
        chunk_size: 4,
        diff_cache: true,
        emit_twins: true,
        flat_urls: false,
        shard_depth: 0,
        emit_search: true,
        theme_shell: true,
        theme_root: Some(theme.display().to_string()),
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

    // With emit_feeds: false, feeds are not written.
    build_site(&cfg).unwrap();
    assert!(dst.join("assets/css/modootoday/base.css").is_file());
    assert!(!dst.join("feed.xml").exists());
    assert!(!dst.join("feed.json").exists());
    assert!(!dst.join("robots.txt").exists());

    // Toggling emit_feeds: true invalidates global_digest and emits all three files.
    cfg.emit_feeds = true;
    build_site(&cfg).unwrap();
    let atom = fs::read_to_string(dst.join("feed.xml")).unwrap();
    let jf: serde_json::Value =
        serde_json::from_str(&fs::read_to_string(dst.join("feed.json")).unwrap()).unwrap();
    let robots = fs::read_to_string(dst.join("robots.txt")).unwrap();
    assert!(atom.contains("https://example.org/docs/feed.xml"));
    assert_eq!(jf["home_page_url"], "https://example.org/docs/");
    assert!(robots.contains("Sitemap: https://example.org/docs/sitemap.xml"));

    // Warm run skips rewriting feed.xml.
    let m1 = fs::metadata(dst.join("feed.xml"))
        .unwrap()
        .modified()
        .unwrap();
    std::thread::sleep(Duration::from_millis(20));
    build_site(&cfg).unwrap();
    let m2 = fs::metadata(dst.join("feed.xml"))
        .unwrap()
        .modified()
        .unwrap();
    assert_eq!(m1, m2);

    // Deleting feed.xml forces globals rebuild on next run.
    fs::remove_file(dst.join("feed.xml")).unwrap();
    build_site(&cfg).unwrap();
    assert!(dst.join("feed.xml").is_file());

    let _ = (
        fs::remove_dir_all(theme),
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(cache),
    );
}

#[test]
fn v211_scss_skip_css_dir_twins_drafts_vectors_nav_and_rtl() {
    use jekyll_modootoday_render::assets::copy_css_dir;
    use jekyll_modootoday_render::liquid_detect::{
        has_dynamic_front_matter, needs_jekyll_fallback,
    };

    // liquid_detect: {% raw %}, multi-backtick, and dynamic front matter.
    assert!(!needs_jekyll_fallback(
        "doc",
        "{% raw %}{{ site.title }}{% endraw %}"
    ));
    assert!(!needs_jekyll_fallback("doc", "Use ``{{ literal }}`` here"));
    assert!(needs_jekyll_fallback(
        "doc",
        "Use `x` then {{ site.title }}"
    ));
    assert!(has_dynamic_front_matter("hero:\n  title: Hi\n"));
    assert!(has_dynamic_front_matter("print: true\n"));
    assert!(!has_dynamic_front_matter("title: Plain\nzoom: false\n"));

    let theme = tmp_dir("v211-theme");
    let css = tmp_dir("v211-css");
    let src = tmp_dir("v211-src");
    let dst = tmp_dir("v211-dst");
    let cache = tmp_dir("v211-cache");

    fs::create_dir_all(theme.join("assets/css")).unwrap();
    fs::write(theme.join("assets/css/raw.scss"), "$x: 1;").unwrap();
    fs::write(theme.join("assets/css/real.css"), "body{}").unwrap();
    fs::create_dir_all(css.join("modootoday")).unwrap();
    fs::write(css.join("modootoday/bundle.css"), "h1{}").unwrap();
    fs::write(css.join("modootoday/ignore.txt"), "nope").unwrap();
    assert_eq!(copy_css_dir(&css, &dst).unwrap(), 1);
    assert!(dst.join("assets/css/modootoday/bundle.css").is_file());
    assert!(!dst.join("assets/css/modootoday/ignore.txt").exists());
    assert_eq!(copy_css_dir(&css, &dst).unwrap(), 0);

    fs::write(
        src.join("index.md"),
        "---\ntitle: Home\nlang: ar\n---\n# Home\n\nBody text\n",
    )
    .unwrap();
    fs::write(
        src.join("draft.md"),
        "---\ntitle: Draft\ndraft: true\n---\n# Draft\n",
    )
    .unwrap();
    fs::write(
        src.join("unpub.md"),
        "---\ntitle: Unpub\npublished: false\n---\n# Unpub\n",
    )
    .unwrap();

    let cfg = BuildConfig {
        source: src.display().to_string(),
        destination: dst.display().to_string(),
        site_url: "https://example.org".into(),
        baseurl: String::new(),
        title: "Docs".into(),
        lang: "en".into(),
        chunk_size: 4,
        diff_cache: true,
        emit_twins: true,
        flat_urls: false,
        shard_depth: 0,
        emit_search: true,
        theme_shell: true,
        theme_root: Some(theme.display().to_string()),
        css_dir: Some(css.display().to_string()),
        emit_feeds: true,
        emit_vectors: true,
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
    let r1 = build_site(&cfg).unwrap();
    assert_eq!(r1.stats.total_pages, 1);
    assert!(!dst.join("assets/css/raw.scss").exists());
    assert!(dst.join("assets/css/real.css").is_file());
    assert!(!dst.join("draft/index.html").exists());
    assert!(!dst.join("unpub/index.html").exists());
    let twin = fs::read_to_string(dst.join("index.md")).unwrap();
    assert!(!twin.starts_with("---") && twin.contains("# Home"));
    let html = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(html.contains("dir=\"rtl\"") && !html.contains("data-theme=\"light\""));
    assert!(dst.join("search-vec.json").is_file() && dst.join("llms-full.txt").is_file());

    // Adding a second page invalidates nav_digest so Home's sidebar/pagination refreshes.
    fs::write(src.join("guide.md"), "---\ntitle: Guide\n---\n# Guide\n").unwrap();
    let r2 = build_site(&cfg).unwrap();
    assert_eq!(r2.stats.total_pages, 2);
    let home2 = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(home2.contains("href=\"/guide/\"") && home2.contains("Guide"));

    let _ = (
        fs::remove_dir_all(theme),
        fs::remove_dir_all(css),
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(cache),
    );
}
