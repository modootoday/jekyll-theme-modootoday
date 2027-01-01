use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::{
    BuildConfig, ChangelogRelease, DirectoryItem, PageLayoutMeta, PostSummary, RoadmapItem,
    ABI_VERSION,
};
use jekyll_modootoday_render::build_site;
use jekyll_modootoday_render::liquid_detect::needs_jekyll_fallback_for;
use jekyll_modootoday_render::theme::chrome::SiteNav;
use jekyll_modootoday_render::theme::layouts::{extra_css_for_layout, parse::parse_layout_meta};
use jekyll_modootoday_render::theme::{render_layout_page, ThemePage};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let ns = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let p = std::env::temp_dir().join(format!("jm-v222-{label}-{ns}"));
    fs::create_dir_all(&p).unwrap();
    p
}

fn cfg(src: &str, dst: &str, diff_cache: bool) -> BuildConfig {
    serde_json::from_value(serde_json::json!({
        "source": src,
        "destination": dst,
        "title": "Acme",
        "theme_shell": true,
        "diff_cache": diff_cache,
        "emit_search": false,
    }))
    .unwrap()
}

fn page<'a>(title: &'a str, desc: &'a str, body: &'a str, nav: &'a SiteNav) -> ThemePage<'a> {
    ThemePage {
        url: "/p/",
        title,
        description: desc,
        lang: "en",
        body_html: body,
        twin_rel: None,
        headings: &[],
        nav,
        doc_feedback: false,
    }
}

fn sample_posts() -> Vec<PostSummary> {
    vec![
        PostSummary {
            url: "/posts/z/".into(),
            title: "Zulu".into(),
            date: "2026-11-01".into(),
            categories: vec!["Release".into()],
            tags: vec!["rust".into(), "cli".into()],
            ..Default::default()
        },
        PostSummary {
            url: "/posts/a/".into(),
            title: "Alpha".into(),
            date: "2025-05-10".into(),
            categories: vec!["Guide".into()],
            tags: vec!["Rust".into()],
            ..Default::default()
        },
    ]
}

fn assert_strict_csp(html: &str) {
    assert!(!html.contains("style="), "unexpected inline style: {html}");
    let mut rest = html;
    while let Some(i) = rest.find("<script") {
        let end = rest[i..].find('>').unwrap() + i;
        assert!(rest[i..=end].contains("src="), "inline script: {html}");
        rest = &rest[end + 1..];
    }
}

#[test]
fn directory_layout_hooks_xss_rejection_and_empty_state() {
    assert_eq!(ABI_VERSION, 1);
    assert_eq!(
        extra_css_for_layout("directory"),
        Some("modootoday-directory.css")
    );
    let nav = SiteNav::default();
    let c = cfg(".", ".", false);
    let meta = PageLayoutMeta {
        layout: "directory".into(),
        preset: "integrations".into(),
        filter: "category".into(),
        directory_items: vec![
            DirectoryItem {
                title: "Safe <App>".into(),
                text: "Connects fast".into(),
                url: "/apps/safe/".into(),
                category: "Sync".into(),
                tags: vec!["oauth".into()],
                new_window: true,
                ..Default::default()
            },
            DirectoryItem {
                title: "JsEvil".into(),
                url: "javascript:alert(1)".into(),
                ..Default::default()
            },
            DirectoryItem {
                title: "DataEvil".into(),
                url: "data:text/html,boom".into(),
                ..Default::default()
            },
            DirectoryItem {
                title: "VbsEvil".into(),
                url: "vbscript:msgbox(1)".into(),
                ..Default::default()
            },
            DirectoryItem {
                title: "UserInfoEvil".into(),
                url: "https://user:pass@evil.example/".into(),
                ..Default::default()
            },
            DirectoryItem {
                title: "CtrlEvil".into(),
                url: "/bad\npath".into(),
                ..Default::default()
            },
        ],
        ..Default::default()
    };
    let html = render_layout_page(&page("Apps", "", "", &nav), &meta, &[], &c, "/sub");
    assert!(html.contains("mt-shell-wide mt-dir-page"));
    assert!(html.contains("modootoday-directory.css"));
    assert!(html.contains("data-preset=\"integrations\""));
    assert!(html.contains("data-filter=\"category\""));
    assert!(html.contains("Safe &lt;App&gt;"));
    assert!(html.contains("href=\"/sub/apps/safe/\""));
    assert!(html.contains("rel=\"noopener noreferrer\""));
    assert!(!html.contains("javascript:") && !html.contains("data:text/html"));
    assert!(!html.contains("vbscript:") && !html.contains("user:pass@"));
    assert!(!html.contains("/bad\npath"));
    assert_strict_csp(&html);

    let empty = PageLayoutMeta {
        layout: "directory".into(),
        ..Default::default()
    };
    let ehtml = render_layout_page(&page("Empty", "", "", &nav), &empty, &[], &c, "");
    assert!(ehtml.contains("mt-dir-empty"));
}

#[test]
fn archive_layout_groups_deterministically_and_handles_empty() {
    assert_eq!(extra_css_for_layout("archive"), Some("modootoday-blog.css"));
    let nav = SiteNav::default();
    let c = cfg(".", ".", false);
    let posts = sample_posts();

    let by_tags = PageLayoutMeta {
        layout: "archive".into(),
        archive_by: "tags".into(),
        ..Default::default()
    };
    let thtml = render_layout_page(&page("Tags", "", "", &nav), &by_tags, &posts, &c, "");
    assert!(thtml.contains("data-by=\"tags\""));
    assert!(thtml.contains("id=\"tags-cli\"") && thtml.contains("id=\"tags-rust\""));
    assert!(thtml.find("id=\"tags-cli\"") < thtml.find("id=\"tags-rust\""));
    assert!(thtml.contains("mt-archive-count\">2<"));
    assert_strict_csp(&thtml);

    let by_cat = PageLayoutMeta {
        layout: "archive".into(),
        archive_by: "categories".into(),
        ..Default::default()
    };
    let chtml = render_layout_page(&page("Cats", "", "", &nav), &by_cat, &posts, &c, "");
    assert!(chtml.contains("data-by=\"categories\""));
    assert!(chtml.find("id=\"categories-guide\"") < chtml.find("id=\"categories-release\""));

    let by_yr = PageLayoutMeta {
        layout: "archive".into(),
        archive_by: "years".into(),
        ..Default::default()
    };
    let yhtml = render_layout_page(&page("Years", "", "", &nav), &by_yr, &posts, &c, "");
    assert!(yhtml.contains("data-by=\"years\""));
    assert!(yhtml.find("id=\"year-2026\"") < yhtml.find("id=\"year-2025\""));
    assert!(yhtml.contains("<time datetime=\"2026-11-01\">2026-11-01</time>"));

    let empty = render_layout_page(&page("Empty", "", "", &nav), &by_tags, &[], &c, "");
    assert!(empty.contains("mt-archive-empty"));
}

#[test]
fn changelog_and_roadmap_layouts_and_parser() {
    assert_eq!(
        extra_css_for_layout("changelog"),
        Some("modootoday-docs-extra.css")
    );
    assert_eq!(
        extra_css_for_layout("roadmap"),
        Some("modootoday-docs-extra.css")
    );
    let nav = SiteNav::default();
    let c = cfg(".", ".", false);
    let cl_meta = parse_layout_meta(
        "kicker: Releases\nreleases:\n  - version: \"2.22.0\"\n    date: 2027-01-01\n    \
         url: javascript:alert(1)\n    added:\n      - Directory parity\n    changed: [SSE]\n    \
         fixed: [Escaping]\n    removed: [Legacy]\n    security:\n      - Safe <URL>\n",
        "changelog",
    );
    let cl_html = render_layout_page(
        &page("Changelog", "What changed", "", &nav),
        &cl_meta,
        &[],
        &c,
        "",
    );
    assert!(cl_html.contains("mt-dx mt-dx-changelog"));
    assert!(cl_html.contains("header class=\"mt-dx-head\""));
    assert!(cl_html.contains("section class=\"mt-dx-release\""));
    assert!(cl_html.contains("<time datetime=\"2027-01-01\">2027-01-01</time>"));
    for k in ["added", "changed", "fixed", "removed", "security"] {
        assert!(cl_html.contains(&format!("mt-dx-cat-{k}")), "missing {k}");
    }
    assert!(cl_html.contains("Safe &lt;URL&gt;"));
    assert!(!cl_html.contains("javascript:"));
    assert_strict_csp(&cl_html);

    let rm_meta = PageLayoutMeta {
        layout: "roadmap".into(),
        roadmap_items: vec![
            RoadmapItem {
                title: "NowItem".into(),
                status: "now".into(),
                text: "Doing".into(),
                url: "/now/".into(),
                ..Default::default()
            },
            RoadmapItem {
                title: "LaterItem".into(),
                status: "later".into(),
                url: "https://u:p@evil.example/".into(),
                ..Default::default()
            },
            RoadmapItem {
                title: "SkipItem".into(),
                status: "unknown".into(),
                ..Default::default()
            },
        ],
        ..Default::default()
    };
    let rm_html = render_layout_page(&page("Roadmap", "Plan", "", &nav), &rm_meta, &[], &c, "");
    assert!(rm_html.contains("mt-dx mt-dx-roadmap"));
    assert!(rm_html.contains("mt-dx-col-now") && rm_html.contains("mt-dx-col-next"));
    assert!(rm_html.contains("mt-dx-col-later"));
    assert!(rm_html.contains("<span class=\"mt-dx-count\">1</span>"));
    assert!(rm_html.contains("<span class=\"mt-dx-count\">0</span>"));
    assert!(!rm_html.contains("SkipItem") && !rm_html.contains("u:p@evil.example"));
    assert_strict_csp(&rm_html);

    let _ = ChangelogRelease::default();
    for lay in ["directory", "archive", "changelog", "roadmap"] {
        assert!(!needs_jekyll_fallback_for(lay, "Plain body", true));
        assert!(needs_jekyll_fallback_for(lay, "{{ site.title }}", true));
        assert!(needs_jekyll_fallback_for(lay, "Plain body", false));
    }
}

#[test]
fn warm_cache_preserves_post_metadata_across_incremental_rebuild() {
    let src = tmp_dir("cache-src");
    let dst = tmp_dir("cache-dst");
    fs::create_dir_all(src.join("_posts")).unwrap();
    fs::write(
        src.join("_posts/2026-12-01-alpha.md"),
        "---\nlayout: post\ntitle: Cached Post\ndate: 2026-12-01\ntags: [warm]\n---\nBody.\n",
    )
    .unwrap();
    fs::write(
        src.join("archive.md"),
        "---\nlayout: archive\ntitle: Archive\narchive: tags\npermalink: /archive/\n---\nIndex.\n",
    )
    .unwrap();
    let c = cfg(src.to_str().unwrap(), dst.to_str().unwrap(), true);
    let r1 = build_site(&c).unwrap();
    assert_eq!(r1.stats.cached_pages, 0);
    let a1 = fs::read_to_string(dst.join("archive/index.html")).unwrap();
    assert!(a1.contains("Cached Post") && a1.contains("id=\"tags-warm\""));

    // Add a new unrelated page so global nav refreshes while the post stays cache-hit.
    fs::write(src.join("about.md"), "---\ntitle: About\n---\nAbout.\n").unwrap();
    let r2 = build_site(&c).unwrap();
    assert!(r2.stats.cached_pages >= 1, "expected warm cache hit");
    let a2 = fs::read_to_string(dst.join("archive/index.html")).unwrap();
    assert!(a2.contains("Cached Post") && a2.contains("id=\"tags-warm\""));
    let _ = (fs::remove_dir_all(src), fs::remove_dir_all(dst));
}
