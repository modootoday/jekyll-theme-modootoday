use jekyll_modootoday_index::{
    build_index, emit_llms_shards, emit_sitemaps, parse_front_matter, DiffKey, GraphPage,
    LlmsEntry, SitemapEntry, SITEMAP_MAX_URLS,
};

#[test]
fn build_index_computes_urls_twins_backlinks_and_crumbs() {
    let pages = vec![
        GraphPage {
            url: "/".into(),
            title: "Home".into(),
            has_twin: true,
            links: vec!["/guide/".into()],
        },
        GraphPage {
            url: "/guide/".into(),
            title: "Guide".into(),
            has_twin: true,
            links: vec!["/guide/setup/".into()],
        },
        GraphPage {
            url: "/guide/setup/".into(),
            title: "Setup".into(),
            has_twin: false,
            links: vec!["/guide/".into()],
        },
    ];
    let idx = build_index(&pages);
    assert_eq!(idx.version, 1);
    assert_eq!(idx.page_urls_bar, "|/|/guide/|/guide/setup/|");
    assert_eq!(
        idx.twins.get("/guide/").map(String::as_str),
        Some("/guide/index.md")
    );
    assert!(!idx.twins.contains_key("/guide/setup/"));
    assert_eq!(
        idx.backlinks["/guide/"]
            .iter()
            .map(|b| b.url.as_str())
            .collect::<Vec<_>>(),
        vec!["/", "/guide/setup/"]
    );
    assert_eq!(
        idx.crumbs["/guide/setup/"]
            .iter()
            .map(|c| c.url.as_str())
            .collect::<Vec<_>>(),
        vec!["/", "/guide/"]
    );
}

#[test]
fn sitemap_shards_at_50000_urls() {
    let total = SITEMAP_MAX_URLS + 1;
    let entries: Vec<SitemapEntry> = (0..total)
        .map(|i| SitemapEntry {
            url: format!("/p/{i:06}/"),
            lastmod: "2026-12-25".into(),
        })
        .collect();
    let out = emit_sitemaps("https://example.com", &entries);
    assert_eq!(out.shard_count, 2);
    assert_eq!(out.files.len(), 3);
    assert_eq!(out.files[0].0, "sitemap.xml");
    assert!(out.files[0].1.contains("<sitemapindex"));
    assert!(out.files[0].1.contains("sitemap-1.xml"));
    assert!(out.files[0].1.contains("sitemap-2.xml"));
    assert_eq!(out.files[1].1.matches("<url>").count(), 50_000);
    assert_eq!(out.files[2].1.matches("<url>").count(), 1);
}

#[test]
fn llms_shards_and_diff_key_and_front_matter() {
    let entries: Vec<LlmsEntry> = (0..5)
        .map(|i| LlmsEntry {
            title: format!("Doc {i}"),
            url: format!("/sec{}/p{i}/", i % 2),
            description: "Desc".into(),
            section: format!("sec{}", i % 2),
        })
        .collect();
    let sharded = emit_llms_shards("Site", &entries, 3);
    assert!(!sharded.included_full);
    assert_eq!(sharded.shard_count, 2);
    assert!(sharded.files[0].1.contains("llms-sec0.txt"));

    let key = DiffKey::compute("2.5.0", 123, b"hello");
    assert!(key.fast_matches(123, 5));
    assert!(key.content_matches("2.5.0", b"hello"));
    assert!(!key.content_matches("2.5.0", b"world"));

    let (meta, body) =
        parse_front_matter("---\ntitle: \"Guide\"\nlayout: doc\nsitemap: false\n---\n# Hi\n");
    assert_eq!(meta.title, "Guide");
    assert_eq!(meta.layout, "doc");
    assert!(!meta.sitemap);
    assert_eq!(body, "# Hi\n");
}
