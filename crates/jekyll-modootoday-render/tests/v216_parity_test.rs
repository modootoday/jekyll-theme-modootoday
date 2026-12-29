use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::BuildConfig;
use jekyll_modootoday_render::liquid_detect::has_dynamic_front_matter;
use jekyll_modootoday_render::{
    build_site, is_supported_component, parse_sections_yaml, render_page_sections, render_sections,
    SectionSpec,
};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let ns = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-v216-{label}-{ns}"));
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

fn setup_sl(
    label: &str,
    yml: &str,
) -> (std::path::PathBuf, std::path::PathBuf, std::path::PathBuf) {
    let (s, d, c) = (
        tmp_dir(&format!("{label}-s")),
        tmp_dir(&format!("{label}-d")),
        tmp_dir(&format!("{label}-c")),
    );
    fs::create_dir_all(s.join("_data")).unwrap();
    fs::write(s.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();
    fs::write(s.join("_data/shortlinks.yml"), yml).unwrap();
    (s, d, c)
}

fn rm(dirs: [&std::path::Path; 3]) {
    for d in dirs {
        let _ = fs::remove_dir_all(d);
    }
}

#[test]
fn showcase_components_supported_and_fallback_guarded() {
    for c in ["pricing", "linkcards", "params", "gallery"] {
        assert!(is_supported_component(c), "missing {c}");
    }
    assert!(!has_dynamic_front_matter(
        "sections:\n  - {c: pricing, name: plans, recommended: 2}\n  - {c: linkcards, name: links}\n  - {c: params, name: api}\n  - {c: gallery, name: shots}\n"
    ));
    for bad in [
        "sections:\n  - {c: pricing, name: plans, recommended: 0}\n",
        "sections:\n  - {c: pricing, name: plans, recommended: top}\n",
        "sections:\n  - {c: gallery, name: shots, visual: custom}\n",
    ] {
        assert!(
            has_dynamic_front_matter(bad),
            "expected fallback for {bad:?}"
        );
    }
    assert_eq!(
        render_page_sections(
            "<h2 id=\"p\">P</h2>\n<p>x</p>",
            "sections: [{c: pricing, name: p, recommended: bad}]\n"
        ),
        "<h2 id=\"p\">P</h2>\n<p>x</p>"
    );
    let parsed =
        parse_sections_yaml("sections:\n  - {c: pricing, name: p, recommended: 2}\n").unwrap();
    assert_eq!(parsed[0].recommended, Some(2));
}

#[test]
fn pricing_linkcards_params_and_gallery_match_liquid() {
    let price_body = "<h1 id=\"t\">Pricing</h1>\n<h2 id=\"plans\">Plans</h2>\n<p>Pick one.</p>\n\
                      <h3 id=\"free\">Free</h3>\n<p><strong>$0</strong></p>\n<p><a href=\"/start/\">Start</a></p>\n\
                      <h3 id=\"pro\">Pro</h3>\n<p><strong>$10</strong></p>\n<p><a href=\"/buy/\">Buy</a></p>";
    let mut ps = spec("pricing", "plans");
    ps.recommended = Some(2);
    let p_html = render_sections(price_body, &[ps]);
    assert!(p_html
        .contains("class=\"mt-section mt-c-pricing\" data-section=\"plans\" data-c=\"pricing\""));
    assert!(p_html
        .contains("<div class=\"mt-plans\">\n<div class=\"mt-plan\"><h3 id=\"free\">Free</h3>"));
    assert!(p_html.contains("<div class=\"mt-plan mt-plan-recommended\"><p class=\"mt-plan-flag\">Recommended</p><h3 id=\"pro\">Pro</h3>"));
    assert!(p_html.contains("<p class=\"mt-actions\"><a href=\"/buy/\">Buy</a></p>"));

    let lc_body = "<h1 id=\"t\">Links</h1>\n<h2 id=\"l\">Links</h2>\n<ul>\
                   <li><a href=\"/a/\">A</a> — One</li>\
                   <li><a href=\"/b/\">B</a> – Two</li>\
                   <li><a href=\"/c/\">C</a> - Three</li></ul>";
    let lc_html = render_sections(lc_body, &[spec("linkcards", "links")]);
    assert!(lc_html.contains("<li><a href=\"/a/\">A</a> One</li>"));
    assert!(lc_html.contains("<li><a href=\"/b/\">B</a> Two</li>"));
    assert!(lc_html.contains("<li><a href=\"/c/\">C</a> Three</li>"));

    let pm_body = "<h1 id=\"t\">API</h1>\n<h2 id=\"p\">Params</h2>\n<table><thead><tr><th>Name</th><th>Need</th></tr></thead>\
                   <tbody><tr><td>id</td><td><code>required</code></td></tr>\
                   <tr><td>k</td><td><code class=\"language-plaintext highlighter-rouge\">required</code></td></tr></tbody></table>";
    let pm_html = render_sections(pm_body, &[spec("params", "api")]);
    assert!(pm_html.contains("<table class=\"mt-table--stack\">"));
    assert!(pm_html.contains("<th scope=\"col\">Name</th>"));
    assert_eq!(
        pm_html
            .matches("<span class=\"mt-param-required\">Required</span>")
            .count(),
        2
    );

    let gal_body = "<h1 id=\"t\">Photos</h1>\n<h2 id=\"g\">Gallery</h2>\n<ul>\
                    <li><img src=\"/a.png\" alt=\"A /> 1\" /></li>\
                    <li><img src=\"/b.png\" alt=\"B\" decoding=\"sync\"></li></ul>";
    let g_html = render_sections(gal_body, &[spec("gallery", "My Shots")]);
    assert!(g_html.contains("<li><a class=\"mt-gallery-thumb\" id=\"my-shots-1-thumb\" href=\"#my-shots-1\"><img src=\"/a.png\" alt=\"A /> 1\" loading=\"lazy\" decoding=\"async\" /></a>"));
    assert!(g_html.contains("<a class=\"mt-lightbox\" id=\"my-shots-1\" href=\"#my-shots-1-thumb\" aria-label=\"Close\"><img src=\"/a.png\" alt=\"A /> 1\" loading=\"lazy\" decoding=\"async\" /><span class=\"mt-lightbox-close\" aria-hidden=\"true\">Close</span></a>"));
    assert!(g_html.contains("id=\"my-shots-2-thumb\""));
    assert!(g_html.contains("decoding=\"sync\" loading=\"lazy\" />"));
}

#[test]
fn shortlinks_prune_removed_stubs_without_touching_unrelated_dirs() {
    let (src, dst, cache) = setup_sl(
        "pr",
        "\"/old/\": \"/s/old-id/\"\n\"/keep/\": \"/s/keep-id/\"\n",
    );
    let cfg = base_cfg(&src, &dst, &cache);
    build_site(&cfg).unwrap();
    assert!(dst.join("s/old-id/index.html").is_file());
    assert!(dst.join("s/keep-id/index.html").is_file());

    for (rel, body) in [
        ("s/custom/index.html", "<html>custom</html>"),
        ("s/with-extra/index.html", "<!-- mt-shortlink -->"),
        ("s/with-extra/note.txt", "keep"),
        ("s/BAD/index.html", "<!-- mt-shortlink -->"),
    ] {
        let p = dst.join(rel);
        fs::create_dir_all(p.parent().unwrap()).unwrap();
        fs::write(p, body).unwrap();
    }
    #[cfg(unix)]
    let outside = {
        let out = tmp_dir("pr-out");
        let ext = out.join("target.html");
        fs::write(&ext, "<!-- mt-shortlink -->").unwrap();
        fs::create_dir_all(dst.join("s/sym-stub")).unwrap();
        std::os::unix::fs::symlink(&ext, dst.join("s/sym-stub/index.html")).unwrap();
        out
    };

    fs::write(
        src.join("_data/shortlinks.yml"),
        "\"/keep/\": \"/s/keep-id/\"\n",
    )
    .unwrap();
    build_site(&cfg).unwrap();
    assert!(!dst.join("s/old-id").exists(), "stale stub was not pruned");
    assert!(dst.join("s/keep-id/index.html").is_file());
    for keep in [
        "s/custom/index.html",
        "s/with-extra/index.html",
        "s/BAD/index.html",
    ] {
        assert!(dst.join(keep).is_file(), "deleted unrelated {keep}");
    }
    #[cfg(unix)]
    {
        assert!(dst.join("s/sym-stub/index.html").symlink_metadata().is_ok());
        assert!(outside.join("target.html").is_file());
        let _ = fs::remove_dir_all(outside);
    }

    fs::write(src.join("_data/shortlinks.yml"), "{}\n").unwrap();
    build_site(&cfg).unwrap();
    assert!(!dst.join("s/keep-id").exists());
    assert!(dst.join("s/custom/index.html").is_file());
    rm([&src, &dst, &cache]);
}

#[test]
fn shortlinks_reject_nested_percent_encoding_and_localize_copy() {
    let bad = [
        "\"/docs/%252e%252e/secret/\": \"/s/n1/\"\n",
        "\"/docs/%25252e%25252e/secret/\": \"/s/n2/\"\n",
        "\"/docs/%252E%252e/secret/\": \"/s/n3/\"\n",
        "\"/docs/%2e%2e%2fsecret/\": \"/s/n4/\"\n",
        "\"/docs/%2500/\": \"/s/n5/\"\n",
        "\"/docs/%250a/\": \"/s/n6/\"\n",
        "\"/%2f/evil.example/\": \"/s/n7/\"\n",
    ];
    for (i, yml) in bad.iter().enumerate() {
        let (src, dst, cache) = setup_sl(&format!("nb{i}"), yml);
        assert!(
            build_site(&base_cfg(&src, &dst, &cache)).is_err(),
            "accepted {yml:?}"
        );
        rm([&src, &dst, &cache]);
    }
    let locales = [
        ("en", "This page has moved.", "Continue to the new page"),
        ("ko", "이 페이지는 옮겨졌어요.", "새 페이지로 이동"),
        ("ko-KR", "이 페이지는 옮겨졌어요.", "새 페이지로 이동"),
        ("ja", "このページは移動しました。", "新しいページへ進む"),
        ("es", "Esta página se ha movido.", "Ir a la nueva página"),
        (
            "fr",
            "Cette page a été déplacée.",
            "Continuer vers la nouvelle page",
        ),
        ("de", "Diese Seite ist umgezogen.", "Weiter zur neuen Seite"),
        ("zh-CN", "此页面已移动。", "前往新页面"),
        ("zh-TW", "此頁面已移動。", "前往新頁面"),
        ("ar", "نُقلت هذه الصفحة.", "المتابعة إلى الصفحة الجديدة"),
        ("xx", "This page has moved.", "Continue to the new page"),
    ];
    for (lang, moved, link) in locales {
        let (src, dst, cache) = setup_sl(&format!("lc-{lang}"), "\"/go/\": \"/s/go12/\"\n");
        let mut cfg = base_cfg(&src, &dst, &cache);
        cfg.lang = lang.into();
        build_site(&cfg).unwrap();
        let stub = fs::read_to_string(dst.join("s/go12/index.html")).unwrap();
        assert!(
            stub.contains(moved) && stub.contains(link),
            "{lang}: {stub}"
        );
        rm([&src, &dst, &cache]);
    }
    let (s4, d4, c4) = setup_sl(
        "quad-enc",
        "\"/docs/%252525252e%252525252e/secret\": \"/s/q4/\"\n",
    );
    assert!(build_site(&base_cfg(&s4, &d4, &c4)).is_err());
    rm([&s4, &d4, &c4]);
}

#[test]
fn code_annotations_toggle_and_cache_invalidation() {
    let (src, dst, cache) = (tmp_dir("ca-src"), tmp_dir("ca-dst"), tmp_dir("ca-cache"));
    fs::write(
        src.join("index.md"),
        "---\ntitle: Code\n---\n# Code\n\n```rust\nlet x = 1; // [!code ++]\n```\n",
    )
    .unwrap();
    let mut cfg = base_cfg(&src, &dst, &cache);
    let r1 = build_site(&cfg).unwrap();
    assert_eq!((r1.stats.rendered_pages, r1.stats.cached_pages), (1, 0));
    let html_off = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(!html_off.contains("mt-cl-add") && html_off.contains("[!code ++]"));
    let r2 = build_site(&cfg).unwrap();
    assert_eq!((r2.stats.rendered_pages, r2.stats.cached_pages), (0, 1));
    cfg.code_annotations = true;
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 1);
    assert!(fs::read_to_string(dst.join("index.html"))
        .unwrap()
        .contains("mt-cl-add"));
    cfg.code_line_numbers = true;
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 1);
    let parsed: BuildConfig = serde_json::from_str(r#"{"source":"a","destination":"b"}"#).unwrap();
    assert!(!parsed.code_annotations && !parsed.code_line_numbers);
    rm([&src, &dst, &cache]);
}
