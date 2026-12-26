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
        emit_feeds: false,
        preset: String::new(),
        cache_dir: Some(cache.display().to_string()),
        llms_full_max_pages: 100,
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
