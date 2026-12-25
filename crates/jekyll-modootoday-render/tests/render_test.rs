use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::BuildConfig;
use jekyll_modootoday_render::shell::{url_to_out_paths, url_to_out_paths_with_mode};
use jekyll_modootoday_render::{build_site, needs_jekyll_fallback};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-render-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn base_cfg(src: &std::path::Path, dst: &std::path::Path, cache: &std::path::Path) -> BuildConfig {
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
        cache_dir: Some(cache.display().to_string()),
        llms_full_max_pages: 100,
    }
}

#[test]
fn detects_custom_liquid_and_aggregate_layouts_while_ignoring_code() {
    assert!(!needs_jekyll_fallback(
        "doc",
        "# Hi\n\n```liquid\n{% if x %}a{% endif %}\n```\n\n`{{ y }}`"
    ));
    assert!(needs_jekyll_fallback("doc", "Hello {{ site.title }}"));
    assert!(needs_jekyll_fallback("doc", "{% include foo.html %}"));
    assert!(needs_jekyll_fallback("sitemap", "# Sitemap"));
    assert!(needs_jekyll_fallback("custom_layout", "# Custom"));
}

#[test]
fn streaming_build_uses_diff_cache_and_emits_fallback_paths() {
    let (src, dst, cache) = (tmp_dir("src"), tmp_dir("dst"), tmp_dir("cache"));
    fs::write(
        src.join("index.md"),
        "---\ntitle: Home\nlayout: doc\n---\n# Home\n\nSee [Guide](/guide/).\n",
    )
    .unwrap();
    fs::create_dir_all(src.join("guide")).unwrap();
    fs::write(
        src.join("guide/index.md"),
        "---\ntitle: Guide\nlayout: doc\n---\n# Guide\n",
    )
    .unwrap();
    fs::write(
        src.join("dyn.md"),
        "---\ntitle: Dynamic\nlayout: doc\n---\n{{ site.time }}\n",
    )
    .unwrap();

    let mut cfg = base_cfg(&src, &dst, &cache);
    cfg.chunk_size = 2;
    let first = build_site(&cfg).unwrap();
    assert_eq!(first.stats.rendered_pages, 2);
    assert_eq!(first.stats.cached_pages, 0);
    assert_eq!(first.fallback_paths, vec!["dyn.md"]);
    assert!(dst.join("index.html").is_file());
    assert!(dst.join("guide/index.md").is_file());
    assert!(dst.join("sitemap.xml").is_file());
    assert!(dst.join("llms.txt").is_file());
    assert!(dst.join("build_index.json").is_file());

    let second = build_site(&cfg).unwrap();
    assert_eq!(second.stats.rendered_pages, 0);
    assert_eq!(second.stats.cached_pages, 2);

    fs::write(
        src.join("guide/index.md"),
        "---\ntitle: Guide v2\nlayout: doc\n---\n# Guide v2\n",
    )
    .unwrap();
    let third = build_site(&cfg).unwrap();
    assert_eq!(third.stats.rendered_pages, 1);
    assert_eq!(third.stats.cached_pages, 1);

    let _ = (
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(cache),
    );
}

#[test]
fn flat_urls_mode_maps_paths_and_invalidates_cache_on_toggle() {
    assert_eq!(
        url_to_out_paths("/docs/page-0000/"),
        (
            "docs/page-0000/index.html".into(),
            "docs/page-0000/index.md".into()
        )
    );
    assert_eq!(
        url_to_out_paths_with_mode("/docs/page-0000/", true),
        ("docs/page-0000.html".into(), "docs/page-0000.md".into())
    );
    assert_eq!(
        url_to_out_paths_with_mode("/", true),
        ("index.html".into(), "index.md".into())
    );

    let (src, dst, cache) = (
        tmp_dir("flat-src"),
        tmp_dir("flat-dst"),
        tmp_dir("flat-cache"),
    );
    fs::create_dir_all(src.join("docs")).unwrap();
    fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();
    fs::write(src.join("docs/page-0000.md"), "---\ntitle: P0\n---\n# P0\n").unwrap();

    let mut cfg = base_cfg(&src, &dst, &cache);
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 2);
    assert!(dst.join("docs/page-0000/index.html").is_file());

    cfg.flat_urls = true;
    let flat_build = build_site(&cfg).unwrap();
    assert_eq!(flat_build.stats.rendered_pages, 2);
    assert_eq!(flat_build.stats.cached_pages, 0);
    assert!(dst.join("docs/page-0000.html").is_file());
    assert!(dst.join("docs/page-0000.md").is_file());

    let _ = (
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(cache),
    );
}

#[test]
fn global_digest_skips_rewriting_global_outputs_on_warm_run() {
    let (src, dst, cache) = (tmp_dir("gd-src"), tmp_dir("gd-dst"), tmp_dir("gd-cache"));
    fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();
    let cfg = base_cfg(&src, &dst, &cache);
    assert_eq!(build_site(&cfg).unwrap().stats.sitemap_shards, 1);

    fs::write(dst.join("sitemap.xml"), "SENTINEL").unwrap();
    let warm = build_site(&cfg).unwrap();
    assert_eq!(warm.stats.cached_pages, 1);
    assert_eq!(
        fs::read_to_string(dst.join("sitemap.xml")).unwrap(),
        "SENTINEL"
    );

    fs::remove_file(dst.join("llms.txt")).unwrap();
    assert_eq!(build_site(&cfg).unwrap().stats.cached_pages, 1);
    assert!(dst.join("llms.txt").is_file());
    assert!(fs::read_to_string(dst.join("sitemap.xml"))
        .unwrap()
        .contains("<urlset"));

    let raw_manifest: serde_json::Value =
        serde_json::from_str(&fs::read_to_string(cache.join("manifest.json")).unwrap()).unwrap();
    fs::write(
        cache.join("manifest.json"),
        serde_json::to_vec(&raw_manifest["pages"]).unwrap(),
    )
    .unwrap();
    assert_eq!(build_site(&cfg).unwrap().stats.cached_pages, 1);

    let _ = (
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(cache),
    );
}

#[test]
fn baseurl_and_transform_apply_and_invalidate_cache_on_toggle() {
    let (src, dst, cache) = (
        tmp_dir("base-src"),
        tmp_dir("base-dst"),
        tmp_dir("base-cache"),
    );
    fs::write(
        src.join("index.md"),
        "---\ntitle: Home\n---\n# Home\n\n> [!NOTE]\n> Hello\n\nUse `status:available` and `kbd:Ctrl+K`.\n",
    )
    .unwrap();
    let mut cfg = base_cfg(&src, &dst, &cache);
    cfg.baseurl = "/sub/".into();
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 1);
    let html = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(html.contains("href=\"/sub/index.md\""), "html: {html}");
    assert!(html.contains("mt-callout-note"), "html: {html}");
    assert!(html.contains("mt-badge-available"), "html: {html}");
    assert!(html.contains("mt-kbd"), "html: {html}");
    assert!(fs::read_to_string(dst.join("sitemap.xml"))
        .unwrap()
        .contains("https://docs.example/sub/"));
    assert!(fs::read_to_string(dst.join("llms.txt"))
        .unwrap()
        .contains("(/sub/)"));

    cfg.baseurl = "/other".into();
    let r2 = build_site(&cfg).unwrap();
    assert_eq!(r2.stats.rendered_pages, 1);
    assert_eq!(r2.stats.cached_pages, 0);
    assert!(fs::read_to_string(dst.join("index.html"))
        .unwrap()
        .contains("href=\"/other/index.md\""));

    let _ = (
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(cache),
    );
}
