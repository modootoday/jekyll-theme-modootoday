use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::BuildConfig;
use jekyll_modootoday_render::liquid_detect::has_dynamic_front_matter;
use jekyll_modootoday_render::{
    build_site, is_supported_component, parse_sections_yaml, render_page_sections,
    render_sections_with_ctx, SectionCtx, SectionSpec,
};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let ns = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-v217-{label}-{ns}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn base_cfg(src: &std::path::Path, dst: &std::path::Path, cache: &std::path::Path) -> BuildConfig {
    BuildConfig {
        source: src.display().to_string(),
        destination: dst.display().to_string(),
        site_url: "https://example.org".into(),
        baseurl: "/docs".into(),
        title: "Docs".into(),
        lang: "en".into(),
        chunk_size: 4,
        diff_cache: true,
        emit_twins: true,
        flat_urls: false,
        shard_depth: 0,
        emit_search: false,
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
    }
}

fn spec(c: &str, name: &str) -> SectionSpec {
    SectionSpec {
        component: Some(c.into()),
        name: Some(name.into()),
        ..SectionSpec::default()
    }
}

#[test]
fn layout_components_supported_and_fallback_guarded() {
    for c in ["install", "subscribe", "tabs", "accordion", "split"] {
        assert!(is_supported_component(c), "missing {c}");
    }
    assert!(!has_dynamic_front_matter(
        "sections:\n\
         \x20 - {c: install, name: app}\n\
         \x20 - {c: subscribe, name: news}\n\
         \x20 - {c: tabs, name: cli, group: os}\n\
         \x20 - {c: accordion, name: faq, exclusive: true}\n\
         \x20 - {c: split, name: demo, side: start, ratio: \"5:7\", visual: code, chrome: terminal}\n"
    ));
    for bad in [
        "sections:\n  - {c: split, name: d, visual: custom}\n",
        "sections:\n  - {c: faq, name: f, visual: code}\n",
        "sections:\n  - {c: split, name: d, side: left}\n",
        "sections:\n  - {c: split, name: d, ratio: \"4:6\"}\n",
        "sections:\n  - {c: split, name: d, chrome: mac}\n",
        "sections:\n  - {c: subscribe, name: s, action: \"https://a.example/x\"}\n",
    ] {
        assert!(
            has_dynamic_front_matter(bad),
            "expected fallback for {bad:?}"
        );
    }
    let parsed = parse_sections_yaml(
        "sections:\n  - {c: split, name: s, side: start, ratio: \"5:7\", visual: code, chrome: terminal}\n",
    )
    .unwrap();
    assert_eq!(parsed[0].side.as_deref(), Some("start"));
    assert_eq!(parsed[0].ratio.as_deref(), Some("5:7"));
    assert_eq!(parsed[0].visual.as_deref(), Some("code"));
    assert_eq!(parsed[0].chrome.as_deref(), Some("terminal"));
    assert_eq!(
        render_page_sections(
            "<h2 id=\"s\">S</h2>\n<p>x</p>",
            "sections: [{c: split, name: s, visual: custom}]\n"
        ),
        "<h2 id=\"s\">S</h2>\n<p>x</p>"
    );
}

#[test]
fn install_and_subscribe_match_liquid_and_enforce_https_xss_safety() {
    let inst_body = "<h1 id=\"t\">App</h1>\n<h2 id=\"get\">Get</h2>\n<p>Install locally.</p>";
    let inst =
        render_sections_with_ctx(inst_body, &[spec("install", "app")], &SectionCtx::default());
    assert!(
        inst.contains("class=\"mt-section mt-c-install\" data-section=\"app\" data-c=\"install\"")
            && inst.contains("<button type=\"button\" class=\"mt-install\" hidden>Install</button>")
            && inst.contains("<p class=\"mt-install-hint\">Your browser can also install this site from its menu or share sheet.</p>")
    );

    let sub_body = "<h1 id=\"t\">News</h1>\n<h2 id=\"s\">Updates</h2>\n<p>Stay tuned.</p>";
    let ok_ctx = SectionCtx {
        subscribe_action: Some("https://forms.example.org/sub?a=1&b=2".into()),
        subscribe_method: Some("post".into()),
        subscribe_field: Some("addr".into()),
        webmcp: true,
        ..SectionCtx::default()
    };
    let ok = render_sections_with_ctx(sub_body, &[spec("subscribe", "news")], &ok_ctx);
    assert!(ok.contains(
        "<form class=\"mt-subscribe\" action=\"https://forms.example.org/sub?a=1&amp;b=2\" method=\"post\" \
         toolname=\"subscribe_updates\" tooldescription=\"Subscribe an email address for site updates\">\
         <label for=\"mt-subscribe-1\">Email address</label>\
         <input id=\"mt-subscribe-1\" type=\"email\" name=\"addr\" autocomplete=\"email\" required>\
         <button type=\"submit\">Subscribe</button></form>"
    ));

    let xss_ctx = SectionCtx {
        subscribe_action: Some("https://forms.example.org/sub?x=\"><script>".into()),
        subscribe_method: Some("post\" onclick=\"x".into()),
        subscribe_field: Some("em\"ail".into()),
        webmcp: false,
        ..SectionCtx::default()
    };
    let xss = render_sections_with_ctx(sub_body, &[spec("subscribe", "news")], &xss_ctx);
    assert!(
        !xss.contains("<script>") && !xss.contains("onclick=\"x") && !xss.contains("toolname=")
    );
    assert!(xss.contains("action=\"https://forms.example.org/sub?x=&quot;&gt;&lt;script&gt;\""));
    assert!(
        xss.contains("method=\"post&quot; onclick=&quot;x\"")
            && xss.contains("name=\"em&quot;ail\"")
    );

    for bad in [
        "http://forms.example.org/sub",
        "javascript:alert(1)",
        "data:text/html,<form>",
        "https://user:pass@forms.example.org/sub",
        "https://forms.example.org/sub\nX-Bad: 1",
        "https://forms.example.org/sub\0x",
        "https://forms.example.org/ sub",
        "https:///missing-host",
        "https://-bad.example.org/sub",
        "https://forms.example.org:abc/sub",
        "https://forms.example.org:+80/sub",
        "https://forms.example.org:0/sub",
        "https://forms.example.org\\@evil.org/",
    ] {
        let ctx = SectionCtx {
            subscribe_action: Some(bad.into()),
            ..Default::default()
        };
        let h = render_sections_with_ctx(sub_body, &[spec("subscribe", "news")], &ctx);
        assert!(!h.contains("<form"), "accepted {bad:?}");
    }
    let none = render_sections_with_ctx(
        sub_body,
        &[spec("subscribe", "news")],
        &SectionCtx::default(),
    );
    assert!(!none.contains("<form"));
}

#[test]
fn tabs_sync_scope_and_accordion_exclusive_attrs() {
    let body = "<h1 id=\"t\">Doc</h1>\n<h2 id=\"a\">A</h2>\n<p>Body.</p>";
    let mut tab = spec("tabs", "cli");
    tab.group = Some("os\"1".into());
    let tc = |s: &str| SectionCtx {
        baseurl: "/docs".into(),
        tabs_sync: Some(s.into()),
        ..Default::default()
    };
    let t_true = render_sections_with_ctx(body, &[tab.clone()], &tc("true"));
    assert!(t_true.contains(
        "class=\"mt-section mt-c-tabs\" data-section=\"cli\" data-c=\"tabs\" \
         data-tabs data-tabs-label=\"Options\" data-tabs-group=\"os&quot;1\" \
         data-tabs-sync=\"true\" data-tabs-scope=\"/docs\""
    ));
    let t_page = render_sections_with_ctx(body, &[tab.clone()], &tc("page"));
    assert!(t_page.contains("data-tabs-sync=\"page\"") && !t_page.contains("data-tabs-scope="));
    let t_off = render_sections_with_ctx(body, &[tab], &tc("false"));
    assert!(
        t_off.contains("data-tabs data-tabs-label=\"Options\"")
            && !t_off.contains("data-tabs-sync=")
    );

    let acc = |v: &str| SectionSpec {
        exclusive: Some(v.into()),
        ..spec("accordion", "faq")
    };
    assert!(render_sections_with_ctx(body, &[acc("true")], &tc("false"))
        .contains("class=\"mt-section mt-c-accordion\" data-section=\"faq\" data-c=\"accordion\" data-accordion-exclusive=\"true\""));
    assert!(render_sections_with_ctx(body, &[acc("g\"1")], &tc("false"))
        .contains("data-accordion-exclusive=\"g&quot;1\""));
    assert!(
        !render_sections_with_ctx(body, &[acc("false")], &tc("false"))
            .contains("data-accordion-exclusive")
    );
}

#[test]
fn split_extracts_mt_code_and_language_blocks_with_terminal_chrome() {
    let mt_code = "<h1 id=\"t\">Home</h1>\n<h2 id=\"d\">Demo</h2>\n<p>Try it.</p>\n\
                   <div class=\"mt-code\"><div class=\"mt-code-head\">sh</div>\
                   <div class=\"language-bash\"><div class=\"highlight\">\
                   <pre class=\"highlight\"><code>echo hi</code></pre></div></div></div>\
                   <p>After.</p>";
    let mut s = spec("split", "demo");
    s.side = Some("start".into());
    s.ratio = Some("5:7".into());
    s.visual = Some("code".into());
    s.chrome = Some("terminal".into());
    let html = render_sections_with_ctx(mt_code, &[s], &SectionCtx::default());
    assert!(html.contains(
        "class=\"mt-section mt-c-split mt-split-start mt-split-5-7\" data-section=\"demo\" data-c=\"split\""
    ));
    assert!(html.contains(
        "<div class=\"mt-section-in\"><div class=\"mt-section-body\"><h2 id=\"d\">Demo</h2>\n<p>Try it.</p>\n<p>After.</p></div>\
         <div class=\"mt-section-visual mt-split-code mt-split-terminal\">\
         <div class=\"mt-split-bar\" aria-hidden=\"true\"><span></span><span></span><span></span></div>\
         <div class=\"mt-code\"><div class=\"mt-code-head\">sh</div>"
    ));

    let lang = "<h1 id=\"t\">Home</h1>\n<h2 id=\"d\">Demo</h2>\n\
                <div class=\"language-rust\"><div class=\"highlight\">\
                <pre class=\"highlight\"><code>fn main() {}</code></pre></div></div>";
    let mut s2 = spec("split", "demo");
    s2.visual = Some("code".into());
    let h2 = render_sections_with_ctx(lang, &[s2.clone()], &SectionCtx::default());
    assert!(
        h2.contains("<div class=\"mt-section-visual mt-split-code\"><div class=\"language-rust\">")
    );
    assert!(!h2.contains("mt-split-terminal") && !h2.contains("mt-split-bar"));

    let plain = "<h1 id=\"t\">Home</h1>\n<h2 id=\"d\">Demo</h2>\n<p>No code.</p>";
    let h3 = render_sections_with_ctx(plain, &[s2], &SectionCtx::default());
    assert!(h3.contains("<div class=\"mt-section-in\"><div class=\"mt-section-body\"><h2 id=\"d\">Demo</h2>\n<p>No code.</p></div></div>"));
}

#[test]
fn build_config_serde_defaults_and_cache_invalidation() {
    let parsed: BuildConfig = serde_json::from_str(r#"{"source":"a","destination":"b"}"#).unwrap();
    assert!(parsed.subscribe_action.is_none() && parsed.subscribe_method.is_none());
    assert!(parsed.subscribe_field.is_none() && parsed.tabs_sync.is_none());

    let (src, dst, cache) = (tmp_dir("s"), tmp_dir("d"), tmp_dir("c"));
    fs::write(
        src.join("index.md"),
        "---\ntitle: Layout\nsections:\n  - {c: tabs, name: t1, group: os}\n  - {c: subscribe, name: sub}\n---\n\
         # Layout\n\n## Tabs\n\nBody.\n\n## Subscribe\n\nJoin.\n",
    )
    .unwrap();
    let mut cfg = base_cfg(&src, &dst, &cache);
    let r1 = build_site(&cfg).unwrap();
    let counts = (
        r1.stats.rendered_pages,
        r1.stats.cached_pages,
        r1.stats.fallback_pages,
    );
    assert_eq!(counts, (1, 0, 0));
    let html1 = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(html1.contains("data-tabs-group=\"os\"") && !html1.contains("data-tabs-sync="));
    assert!(!html1.contains("<form"));
    assert_eq!(build_site(&cfg).unwrap().stats.cached_pages, 1);

    cfg.tabs_sync = Some("true".into());
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 1);
    let h2 = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(h2.contains("data-tabs-sync=\"true\" data-tabs-scope=\"/docs\""));

    cfg.subscribe_action = Some("https://forms.example.org/join".into());
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 1);
    let h3 = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(h3.contains("<form class=\"mt-subscribe\" action=\"https://forms.example.org/join\" method=\"post\">") && h3.contains("id=\"mt-subscribe-2\""));

    cfg.subscribe_field = Some("mail".into());
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 1);
    assert!(fs::read_to_string(dst.join("index.html"))
        .unwrap()
        .contains("name=\"mail\""));

    for d in [&src, &dst, &cache] {
        let _ = fs::remove_dir_all(d);
    }
}
