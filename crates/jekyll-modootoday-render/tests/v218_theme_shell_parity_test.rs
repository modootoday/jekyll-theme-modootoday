use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::BuildConfig;
use jekyll_modootoday_render::theme::feedback::{render_doc_feedback, render_open_in};
use jekyll_modootoday_render::{build_site, SectionCtx};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let ns = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-v218-{label}-{ns}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn base_cfg(src: &std::path::Path, dst: &std::path::Path, cache: &std::path::Path) -> BuildConfig {
    serde_json::from_value(serde_json::json!({
        "source": src.display().to_string(),
        "destination": dst.display().to_string(),
        "site_url": "https://docs.example",
        "baseurl": "/v2",
        "title": "Docs",
        "theme_shell": true,
        "emit_search": false,
        "cache_dir": cache.display().to_string(),
        "llms_full_max_pages": 100
    }))
    .unwrap()
}

#[test]
fn build_config_serde_defaults_and_webmcp_ctx() {
    let cfg: BuildConfig = serde_json::from_str(r#"{"source":"a","destination":"b"}"#).unwrap();
    assert!(!cfg.webmcp);
    assert!(cfg.doc_feedback_repo.is_none() && cfg.doc_feedback_url.is_none());
    assert!(cfg.doc_feedback_labels.is_empty() && cfg.open_in.is_empty());

    let mut on = cfg.clone();
    on.webmcp = true;
    assert!(!SectionCtx::from_build_config(&cfg, "/v2").webmcp);
    assert!(SectionCtx::from_build_config(&on, "/v2").webmcp);
}

#[test]
fn doc_feedback_repo_labels_url_escaping_and_security_rejection() {
    let mut cfg: BuildConfig = serde_json::from_str(r#"{"source":"a","destination":"b"}"#).unwrap();
    cfg.doc_feedback_repo = Some("acme/docs".into());
    cfg.doc_feedback_labels = vec!["docs".into(), "good first".into()];
    let html = render_doc_feedback(&cfg, true, "A & <B>", "https://docs.example/v2/p/");
    assert!(html.contains("<aside class=\"mt-feedback\" aria-label=\"Was this page helpful?\">"));
    assert_eq!(
        html.matches("rel=\"noopener noreferrer\" target=\"_blank\"")
            .count(),
        2
    );
    assert!(html.contains("https://github.com/acme/docs/issues/new?title=Feedback%3A%20A%20%26%20%3CB%3E&amp;body=Helpful%3A%20yes"));
    assert!(html.contains("&amp;labels=docs%2Cgood%20first"));
    assert!(!html.contains("&amp;amp;"));
    assert!(render_doc_feedback(&cfg, false, "A", "https://docs.example/v2/p/").is_empty());

    for bad_repo in [
        "acme",
        "acme/docs/extra",
        "./docs",
        "../docs",
        "acme/.",
        "acme/..",
        "acme/my docs",
        "acme@evil/docs",
        "acme:80/docs",
        "acme/docs?x=1",
        "acme/docs#frag",
        "acme/docs\r\n",
        "acme\\docs",
    ] {
        cfg.doc_feedback_repo = Some(bad_repo.into());
        assert!(
            render_doc_feedback(&cfg, true, "T", "https://docs.example/").is_empty(),
            "accepted bad repo {bad_repo:?}"
        );
    }

    cfg.doc_feedback_repo = None;
    cfg.doc_feedback_url = Some("https://fb.example.org/hook?src=docs#top".into());
    let u = render_doc_feedback(&cfg, true, "T", "https://docs.example/a/");
    assert!(u.contains("href=\"https://fb.example.org/hook?src=docs&amp;helpful=yes&amp;page=https%3A%2F%2Fdocs.example%2Fa%2F#top\""));
    assert!(u.contains("href=\"https://fb.example.org/hook?src=docs&amp;helpful=no&amp;page=https%3A%2F%2Fdocs.example%2Fa%2F#top\""));
    assert!(!u.contains("&amp;amp;"));

    for bad_url in [
        "http://fb.example.org/hook",
        "https://user:pass@fb.example.org/hook",
        "https://fb.example.org/hook\r\nX-Injected: 1",
        "https://fb.example.org/ hook",
        "https://fb.example.org/hook\0",
        "javascript:alert(1)",
        "https:///no-host",
    ] {
        cfg.doc_feedback_url = Some(bad_url.into());
        assert!(
            render_doc_feedback(&cfg, true, "T", "https://docs.example/").is_empty(),
            "accepted bad url {bad_url:?}"
        );
    }
}

#[test]
fn open_in_emits_all_five_providers_single_rel_and_encoded_twin() {
    let list = [
        "claude",
        "chatgpt",
        "perplexity",
        "gemini",
        "grok",
        "unknown",
    ]
    .into_iter()
    .map(str::to_owned)
    .collect::<Vec<_>>();
    let twin_abs = "https://docs.example/v2/guide/intro.md";
    let enc = "Read%20and%20summarize%20https%3A%2F%2Fdocs.example%2Fv2%2Fguide%2Fintro.md";
    let html = render_open_in(&list, "/v2/guide/intro.md", twin_abs);
    assert!(html.contains(
        "<details class=\"mt-menu mt-page-actions\" data-mt-twin=\"/v2/guide/intro.md\">"
    ));
    assert_eq!(
        html.matches("rel=\"noopener noreferrer\" target=\"_blank\"")
            .count(),
        5
    );
    assert!(html.contains(&format!("href=\"https://claude.ai/new?q={enc}\"")));
    assert!(html.contains(&format!("href=\"https://chatgpt.com/?q={enc}\"")));
    assert!(html.contains(&format!(
        "href=\"https://www.perplexity.ai/search?q={enc}\""
    )));
    assert!(html.contains(&format!(
        "href=\"https://www.google.com/search?udm=50&amp;q={enc}\""
    )));
    assert!(html.contains(&format!("href=\"https://grok.com/?q={enc}\"")));
    assert!(!html.contains("unknown") && !html.contains("&amp;amp;"));
    assert!(render_open_in(&list, "/a.md", "").is_empty());
}

#[test]
fn theme_shell_wires_webmcp_feedback_page_override_open_in_and_digest_invalidation() {
    let (src, dst, cache) = (tmp_dir("s"), tmp_dir("d"), tmp_dir("c"));
    fs::write(
        src.join("index.md"),
        "---\ntitle: Home\nsections:\n  - {c: subscribe, name: sub}\n---\n# Home\n\n## Join\n\nNews.\n",
    )
    .unwrap();
    fs::write(
        src.join("quiet.md"),
        "---\ntitle: Quiet\ndoc_feedback: false\n---\n# Quiet\n\nNo feedback here.\n",
    )
    .unwrap();

    let mut cfg = base_cfg(&src, &dst, &cache);
    cfg.subscribe_action = Some("https://forms.example.org/sub".into());
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 2);
    let h0 = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(
        !h0.contains("toolname=") && !h0.contains("mt-feedback") && !h0.contains("mt-page-actions")
    );
    assert_eq!(build_site(&cfg).unwrap().stats.cached_pages, 2);

    cfg.webmcp = true;
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 2);
    assert!(fs::read_to_string(dst.join("index.html"))
        .unwrap()
        .contains("toolname=\"subscribe_updates\""));

    cfg.doc_feedback_repo = Some("acme/docs".into());
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 2);
    assert!(fs::read_to_string(dst.join("index.html"))
        .unwrap()
        .contains("class=\"mt-feedback\""));
    assert!(!fs::read_to_string(dst.join("quiet/index.html"))
        .unwrap()
        .contains("class=\"mt-feedback\""));

    cfg.doc_feedback_labels = vec!["docs".into()];
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 2);
    assert!(fs::read_to_string(dst.join("index.html"))
        .unwrap()
        .contains("labels=docs"));

    cfg.doc_feedback_repo = None;
    cfg.doc_feedback_url = Some("https://fb.example.org/submit".into());
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 2);
    assert!(fs::read_to_string(dst.join("index.html"))
        .unwrap()
        .contains("https://fb.example.org/submit?helpful=yes"));

    cfg.open_in = vec!["claude".into(), "gemini".into()];
    assert_eq!(build_site(&cfg).unwrap().stats.rendered_pages, 2);
    let h5 = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(h5.contains("https://claude.ai/new?q=") && h5.contains("udm=50&amp;q="));

    // Encoded traversal slug rejected; case-insensitive FALSE front matter hides feedback.
    cfg.doc_feedback_url = None;
    cfg.doc_feedback_repo = Some("org/repo%2f..%2fx".into());
    build_site(&cfg).unwrap();
    assert!(!fs::read_to_string(dst.join("index.html"))
        .unwrap()
        .contains("class=\"mt-feedback\""));

    cfg.doc_feedback_repo = Some("acme/docs".into());
    fs::write(
        src.join("quiet.md"),
        "---\ntitle: Quiet\ndoc_feedback: FALSE\n---\n# Quiet\n",
    )
    .unwrap();
    build_site(&cfg).unwrap();
    assert!(!fs::read_to_string(dst.join("quiet/index.html"))
        .unwrap()
        .contains("class=\"mt-feedback\""));

    for d in [&src, &dst, &cache] {
        let _ = fs::remove_dir_all(d);
    }
}
