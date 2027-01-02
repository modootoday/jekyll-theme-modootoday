use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::{
    BuildConfig, HeroAction, HeroSpec, HubCard, PageLayoutMeta, PostSummary, ABI_VERSION,
};
use jekyll_modootoday_render::build_site;
use jekyll_modootoday_render::liquid_detect::{
    has_dynamic_front_matter_for, needs_jekyll_fallback, needs_jekyll_fallback_for,
};
use jekyll_modootoday_render::theme::chrome::SiteNav;
use jekyll_modootoday_render::theme::layouts::{
    extra_css_for_layout, parse::parse_layout_meta, safe_href,
};
use jekyll_modootoday_render::theme::{render_layout_page, ThemePage};

fn sample_cfg(src: &str, dst: &str) -> BuildConfig {
    let json = serde_json::json!({
        "source": src,
        "destination": dst,
        "title": "Acme",
        "theme_shell": true,
        "diff_cache": false,
        "emit_search": false,
    });
    serde_json::from_value(json).unwrap()
}

fn page<'a>(
    url: &'a str,
    title: &'a str,
    desc: &'a str,
    body: &'a str,
    nav: &'a SiteNav,
) -> ThemePage<'a> {
    ThemePage {
        url,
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

fn post(url: &str, title: &str, date: &str, cat: &str, featured: bool) -> PostSummary {
    PostSummary {
        url: url.to_owned(),
        title: title.to_owned(),
        excerpt: format!("Excerpt for {title}"),
        date: date.to_owned(),
        featured,
        categories: vec![cat.to_owned()],
        tags: vec!["release".to_owned()],
    }
}

#[test]
fn safe_href_rejects_xss_schemes_and_control_chars() {
    assert_eq!(safe_href("javascript:alert(1)", ""), None);
    assert_eq!(safe_href("DATA:text/html,hi", ""), None);
    assert_eq!(safe_href("vbscript:msgbox(1)", ""), None);
    assert_eq!(safe_href("//evil.example/x", ""), None);
    assert_eq!(safe_href("https://user:pass@evil.example/x", ""), None);
    assert_eq!(safe_href("/ok\npath", ""), None);
    assert_eq!(safe_href("/docs/", "/sub").as_deref(), Some("/sub/docs/"));
    assert_eq!(
        safe_href("https://example.com/a?b=1&c=2", "").as_deref(),
        Some("https://example.com/a?b=1&amp;c=2")
    );
    assert_eq!(ABI_VERSION, 1);
}

#[test]
fn home_and_hub_layouts_emit_expected_hooks_and_escape_html() {
    let nav = SiteNav::default();
    let cfg = sample_cfg(".", ".");
    let home_meta = PageLayoutMeta {
        layout: "home".to_owned(),
        hero: Some(HeroSpec {
            title: "Ship <Fast>".to_owned(),
            text: "Plain Markdown".to_owned(),
            image: None,
            actions: vec![
                HeroAction {
                    label: "Start".to_owned(),
                    url: "/docs/".to_owned(),
                },
                HeroAction {
                    label: "Evil".to_owned(),
                    url: "javascript:alert(1)".to_owned(),
                },
            ],
        }),
        list_title: "Recent".to_owned(),
        show_excerpts: true,
        ..Default::default()
    };
    let posts = vec![post("/p1/", "First Post", "2026-12-01", "Updates", false)];
    let html = render_layout_page(
        &page("/", "Home", "Intro", "<p>Body</p>", &nav),
        &home_meta,
        &posts,
        &cfg,
        "",
    );
    assert!(html.contains("mt-shell-wide mt-home"));
    assert!(html.contains("class=\"mt-hero-title\">Ship &lt;Fast&gt;</h1>"));
    assert!(html.contains("href=\"/docs/\""));
    assert!(!html.contains("javascript:"));
    assert!(html.contains("class=\"mt-blog mt-home-posts\""));
    assert!(!html.contains("style=\""));

    let hub_meta = PageLayoutMeta {
        layout: "hub".to_owned(),
        kicker: "Guides".to_owned(),
        cards: vec![
            HubCard {
                title: "CLI & API".to_owned(),
                text: "Ref".to_owned(),
                url: "/cli/".to_owned(),
                new_window: true,
            },
            HubCard {
                title: "Blocked".to_owned(),
                text: String::new(),
                url: "data:text/html,x".to_owned(),
                new_window: false,
            },
        ],
        ..Default::default()
    };
    let hub_html = render_layout_page(
        &page("/guides/", "Guides", "All guides", "<p>Overview</p>", &nav),
        &hub_meta,
        &[],
        &cfg,
        "",
    );
    assert!(hub_html.contains("modootoday-docs-extra.css"));
    assert!(hub_html.contains("class=\"mt-dx mt-dx-hub\""));
    assert!(hub_html.contains("aria-labelledby=\"mt-dx-title\""));
    assert!(hub_html.contains("ul class=\"mt-dx-cards\" role=\"list\""));
    assert!(hub_html.contains("CLI &amp; API"));
    assert!(!hub_html.contains("data:text/html"));
}

#[test]
fn blog_variants_empty_state_and_news_sections() {
    let nav = SiteNav::default();
    let cfg = sample_cfg(".", ".");
    let posts = vec![
        post("/n1/", "Lead Story", "2026-12-10", "Tech", true),
        post("/n2/", "Second", "2026-12-09", "Tech", false),
        post("/n3/", "Third", "2026-12-08", "Policy", false),
        post("/n4/", "Fourth", "2026-12-07", "Policy", false),
    ];
    let mag = PageLayoutMeta {
        layout: "blog".to_owned(),
        variant: "magazine".to_owned(),
        per_page: 2,
        archive_url: "/tags/".to_owned(),
        ..Default::default()
    };
    let b_html = render_layout_page(
        &page("/blog/", "Blog", "", "<p>Notes</p>", &nav),
        &mag,
        &posts,
        &cfg,
        "",
    );
    assert!(b_html.contains("modootoday-blog.css"));
    assert!(b_html.contains("class=\"mt-blog\" data-variant=\"magazine\""));
    assert!(b_html.contains("mt-post-card mt-post-featured"));
    assert!(b_html.contains("rel=\"next\" href=\"/tags/\""));

    let empty = PageLayoutMeta {
        layout: "blog".to_owned(),
        category: "Missing".to_owned(),
        ..Default::default()
    };
    let e_html = render_layout_page(
        &page("/blog/", "Blog", "", "", &nav),
        &empty,
        &posts,
        &cfg,
        "",
    );
    assert!(e_html.contains("class=\"mt-archive-empty\""));

    let news = PageLayoutMeta {
        layout: "news".to_owned(),
        secondary: Some(1),
        latest: Some(1),
        news_sections: vec!["Policy".to_owned()],
        ..Default::default()
    };
    let n_html = render_layout_page(
        &page("/news/", "News", "", "<p>Masthead</p>", &nav),
        &news,
        &posts,
        &cfg,
        "",
    );
    assert!(n_html.contains("class=\"mt-news\""));
    assert!(n_html.contains("class=\"mt-news-masthead mt-doc\""));
    assert!(n_html.contains("data-part=\"lead\""));
    assert!(n_html.contains("data-part=\"secondary\""));
    assert!(n_html.contains("data-part=\"latest\""));
    assert!(n_html.contains("data-category=\"policy\""));
    assert_eq!(extra_css_for_layout("hub"), &["modootoday-docs-extra.css"]);
    assert_eq!(extra_css_for_layout("blog"), &["modootoday-blog.css"]);
    assert_eq!(extra_css_for_layout("news"), &["modootoday-blog.css"]);
    assert_eq!(extra_css_for_layout("doc"), &[] as &[&str]);
}

#[test]
fn fallback_detection_and_build_site_end_to_end() {
    assert!(needs_jekyll_fallback("blog", "# Blog"));
    assert!(!needs_jekyll_fallback_for("blog", "# Blog", true));
    assert!(!needs_jekyll_fallback_for("news", "# News", true));
    assert!(needs_jekyll_fallback_for("blog", "{{ site.title }}", true));
    assert!(!has_dynamic_front_matter_for(
        "hero:\n  title: Hi\n",
        "home",
        true
    ));
    assert!(has_dynamic_front_matter_for(
        "hero:\n  title: Hi\n",
        "home",
        false
    ));

    let parsed = parse_layout_meta(
        "layout: hub\nkicker: Docs\ncards:\n  - title: Quickstart\n    url: /start/\n",
        "hub",
    );
    assert_eq!(parsed.kicker, "Docs");
    assert_eq!(parsed.cards.len(), 1);

    let stamp = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let root = std::env::temp_dir().join(format!("mt-layout-parity-{stamp}"));
    let src = root.join("src");
    let dst = root.join("dst");
    fs::create_dir_all(src.join("_posts")).unwrap();
    fs::write(
        src.join("index.md"),
        "---\nlayout: home\ntitle: Welcome\nhero:\n  title: Hero Title\n  text: Sub\n  actions:\n    - label: Read\n      url: /hub/\n---\n\nHello.\n",
    ).unwrap();
    fs::write(
        src.join("hub.md"),
        "---\nlayout: hub\ntitle: Hub\ndescription: Links\npermalink: /hub/\ncards:\n  - title: Blog\n    text: Updates\n    url: /blog/\n---\n\nOverview.\n",
    ).unwrap();
    fs::write(
        src.join("blog.md"),
        "---\nlayout: blog\ntitle: Blog\nvariant: grid\npermalink: /blog/\n---\n\nAll posts.\n",
    )
    .unwrap();
    fs::write(
        src.join("news.md"),
        "---\nlayout: news\ntitle: News\npermalink: /news/\nnews_sections: [Updates]\n---\n\nDaily.\n",
    ).unwrap();
    fs::write(
        src.join("_posts/2026-12-10-hello.md"),
        "---\nlayout: post\ntitle: Hello Post\ndate: 2026-12-10\ncategories: [Updates]\nfeatured: true\n---\n\nPost body.\n",
    ).unwrap();

    let cfg = sample_cfg(&src.to_string_lossy(), &dst.to_string_lossy());
    let report = build_site(&cfg).unwrap();
    assert_eq!(report.stats.fallback_pages, 0);

    let home = fs::read_to_string(dst.join("index.html")).unwrap();
    let hub = fs::read_to_string(dst.join("hub/index.html")).unwrap();
    let blog = fs::read_to_string(dst.join("blog/index.html")).unwrap();
    let news = fs::read_to_string(dst.join("news/index.html")).unwrap();
    assert!(home.contains("class=\"mt-hero-title\">Hero Title</h1>"));
    assert!(home.contains("Hello Post"));
    assert!(hub.contains("modootoday-docs-extra.css") && !hub.contains("Quickstart"));
    assert!(hub.contains("ul class=\"mt-dx-cards\" role=\"list\""));
    assert!(blog.contains("data-variant=\"grid\"") && blog.contains("Hello Post"));
    assert!(news.contains("class=\"mt-news\"") && news.contains("Hello Post"));

    let _ = fs::remove_dir_all(&root);
}
