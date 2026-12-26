use std::fs;
#[cfg(unix)]
use std::os::unix::fs::symlink;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_index::graph::{build_index_from_refs, GraphPageRef};
use jekyll_modootoday_index::{
    build_index, emit_llms_shards, emit_search_shards, emit_sitemaps, html_to_search_text,
    parse_front_matter, scan_markdown_files, DiffKey, GraphPage, LlmsEntry, SearchEntry,
    SitemapEntry, SITEMAP_MAX_URLS,
};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-idx-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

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
    assert!(!sharded.files.iter().any(|(n, _)| n == "llms-full.txt"));

    let full = emit_llms_shards("Site", &entries[..2], 5);
    assert!(full.included_full);
    assert_eq!(full.shard_count, 0);
    assert_eq!(
        full.files
            .iter()
            .map(|(n, _)| n.as_str())
            .collect::<Vec<_>>(),
        vec!["llms.txt", "llms-full.txt"]
    );
    assert!(full.files[1]
        .1
        .starts_with("# Site\n\n## Doc 0\nURL: /sec0/p0/\n\nDesc\n\n"));
    assert!(full.files[1]
        .1
        .contains("## Doc 1\nURL: /sec1/p1/\n\nDesc\n\n"));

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

#[test]
fn parallel_scan_is_deterministic_and_skips_symlinks_and_ignored_dirs() {
    let root = tmp_dir("scan");
    let outside = tmp_dir("scan-out");
    fs::write(outside.join("secret.md"), "# secret").unwrap();
    for sub in [
        "a/deep",
        "b",
        "c",
        ".git",
        ".github",
        ".bundle",
        "_site",
        "_drafts",
        "node_modules",
        "vendor",
    ] {
        fs::create_dir_all(root.join(sub)).unwrap();
    }
    fs::write(root.join("index.md"), "# root").unwrap();
    fs::write(root.join("a/one.md"), "# 1").unwrap();
    fs::write(root.join("a/deep/two.markdown"), "# 2").unwrap();
    fs::write(root.join("b/three.md"), "# 3").unwrap();
    fs::write(root.join("c/ignore.txt"), "skip").unwrap();
    fs::write(root.join(".git/nope.md"), "skip").unwrap();
    fs::write(root.join(".github/nope.md"), "skip").unwrap();
    fs::write(root.join(".bundle/nope.md"), "skip").unwrap();
    fs::write(root.join("_site/nope.md"), "skip").unwrap();
    fs::write(root.join("_drafts/nope.md"), "skip").unwrap();
    fs::write(root.join("vendor/nope.md"), "skip").unwrap();
    #[cfg(unix)]
    {
        symlink(outside.join("secret.md"), root.join("a/link.md")).unwrap();
        symlink(&outside, root.join("linked_dir")).unwrap();
    }

    let first = scan_markdown_files(&root).unwrap();
    let second = scan_markdown_files(&root).unwrap();
    let paths: Vec<&str> = first.iter().map(|f| f.rel_path.as_str()).collect();
    assert_eq!(
        paths,
        vec!["a/deep/two.markdown", "a/one.md", "b/three.md", "index.md"]
    );
    assert_eq!(first, second);

    let links = vec!["/a/".to_owned()];
    let refs = [
        GraphPageRef {
            url: "/",
            title: "Home",
            has_twin: true,
            links: &links,
        },
        GraphPageRef {
            url: "/a/",
            title: "A",
            has_twin: false,
            links: &[],
        },
    ];
    let owned = vec![
        GraphPage {
            url: "/".into(),
            title: "Home".into(),
            has_twin: true,
            links: links.clone(),
        },
        GraphPage {
            url: "/a/".into(),
            title: "A".into(),
            has_twin: false,
            links: vec![],
        },
    ];
    assert_eq!(build_index_from_refs(&refs), build_index(&owned));

    let _ = fs::remove_dir_all(root);
    let _ = fs::remove_dir_all(outside);
}

#[test]
fn search_shards_group_by_language_sort_deterministically_and_strip_html() {
    let text = html_to_search_text(
        "<p>Hello <b>world</b> &amp; friends &lt;3</p> extra words",
        4,
    );
    assert_eq!(text, "Hello world & friends");

    let entries = vec![
        SearchEntry {
            title: "Zed".into(),
            url: "/z/".into(),
            text: "last".into(),
            headings: vec!["H1".into()],
            lang: "en".into(),
        },
        SearchEntry {
            title: "Alpha".into(),
            url: "/a/".into(),
            text: "first".into(),
            headings: vec![],
            lang: "".into(),
        },
        SearchEntry {
            title: "가이드".into(),
            url: "/ko/guide/".into(),
            text: "설명".into(),
            headings: vec!["시작".into()],
            lang: "KO".into(),
        },
    ];
    let out = emit_search_shards("en", "/sub/", &entries);
    assert_eq!(out.shard_count, 2);
    let names: Vec<&str> = out.files.iter().map(|(n, _)| n.as_str()).collect();
    assert_eq!(names, vec!["search.json", "ko/search.json"]);

    let def: serde_json::Value = serde_json::from_str(&out.files[0].1).unwrap();
    let ko: serde_json::Value = serde_json::from_str(&out.files[1].1).unwrap();
    assert_eq!(def[0]["url"], "/sub/a/");
    assert_eq!(def[1]["url"], "/sub/z/");
    assert_eq!(def[1]["headings"][0], "H1");
    assert_eq!(ko[0]["url"], "/sub/ko/guide/");
    assert_eq!(ko[0]["title"], "가이드");
}
