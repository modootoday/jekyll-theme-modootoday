use std::fs;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::{BuildConfig, ABI_VERSION};
use jekyll_modootoday_render::build_site;
use jekyll_modootoday_render::liquid_detect::{
    has_dynamic_front_matter_for, hero_is_native, needs_jekyll_fallback_for,
};
use jekyll_modootoday_render::theme::chrome::SiteNav;
use jekyll_modootoday_render::theme::layouts::{extra_css_for_layout, parse::parse_layout_meta};
use jekyll_modootoday_render::theme::{render_layout_page, ThemePage};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let ns = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let p = std::env::temp_dir().join(format!("jm-v225-{label}-{ns}"));
    fs::create_dir_all(&p).unwrap();
    p
}
fn cfg(src: &str, dst: &str) -> BuildConfig {
    serde_json::from_value(serde_json::json!({
        "source": src, "destination": dst, "title": "Acme",
        "theme_shell": true, "emit_search": false
    }))
    .unwrap()
}
fn page<'a>(t: &'a str, d: &'a str, body: &'a str, nav: &'a SiteNav) -> ThemePage<'a> {
    ThemePage {
        url: "/p/",
        title: t,
        description: d,
        lang: "en",
        body_html: body,
        twin_rel: None,
        headings: &[],
        nav,
        doc_feedback: false,
    }
}
fn assert_strict_csp(html: &str) {
    assert!(!html.contains("style="), "inline style: {html}");
    let mut rest = html;
    while let Some(i) = rest.find("<script") {
        let end = rest[i..].find('>').unwrap() + i;
        assert!(rest[i..=end].contains("src="), "inline script: {html}");
        rest = &rest[end + 1..];
    }
}

#[test]
fn marketing_six_css_hooks_hex_allowlist_and_xss_rejection() {
    assert_eq!(ABI_VERSION, 1);
    for l in ["brand", "contact", "download", "feature", "links"] {
        assert_eq!(extra_css_for_layout(l), &["modootoday-marketing.css"]);
        assert!(!needs_jekyll_fallback_for(l, "Plain body", true));
        assert!(needs_jekyll_fallback_for(l, "{{ site.title }}", true));
        assert!(needs_jekyll_fallback_for(l, "Plain body", false));
    }
    assert_eq!(
        extra_css_for_layout("pricing"),
        &[
            "modootoday-marketing.css",
            "modootoday/showcase/pricing.css"
        ]
    );
    let nav = SiteNav::default();
    let c = cfg(".", ".");

    let brand_m = parse_layout_meta(
        "actions:\n  - {label: Docs, url: /docs/}\ncolors:\n  - {name: Good, hex: \"#1a2b3c\"}\n  - {name: Evil, hex: \"red\\\" onclick=\\\"x\"}\nassets:\n  - {label: Logo, url: /logo.svg, format: SVG}\n  - {label: Bad, url: javascript:alert(1)}\n",
        "brand",
    );
    let bh = render_layout_page(
        &page("Brand", "Kit", "<p>Use.</p>", &nav),
        &brand_m,
        &[],
        &c,
        "/b",
    );
    assert!(bh.contains("mt-mk mt-mk-brand") && bh.contains("fill=\"#1a2b3c\""));
    assert!(bh.contains("fill=\"#888888\"") && !bh.contains("onclick=\"x"));
    assert!(bh.contains("href=\"/b/logo.svg\"") && !bh.contains("javascript:"));
    assert_strict_csp(&bh);

    let ct_m = parse_layout_meta(
        "contacts:\n  - {label: Mail, value: hi@example.com, url: mailto:hi@example.com}\n  - {label: Evil, url: data:text/html,x}\nform:\n  action: https://forms.example.com/in\n  fields: [name, email, message]\n",
        "contact",
    );
    let ch = render_layout_page(&page("Contact", "", "", &nav), &ct_m, &[], &c, "");
    assert!(
        ch.contains("mt-mk-contacts--form")
            && ch.contains("action=\"https://forms.example.com/in\"")
    );
    assert!(ch.contains("mailto:hi@example.com") && !ch.contains("data:text/html"));
    assert_strict_csp(&ch);

    let ct_evil = parse_layout_meta("form:\n  action: javascript:alert(1)\n", "contact");
    let ch_e = render_layout_page(&page("Contact", "", "", &nav), &ct_evil, &[], &c, "");
    assert!(!ch_e.contains("mt-mk-form") && !ch_e.contains("javascript:"));

    let dl_m = parse_layout_meta(
        "version: \"2.25.0\"\ndate: 2027-01-02\ndownloads:\n  - {label: Bin, url: /dl/bin.tgz, size: 4MB, checksum: \"0123456789abcdef0123456789abcdef\"}\n",
        "download",
    );
    let dh = render_layout_page(&page("Download", "", "", &nav), &dl_m, &[], &c, "");
    assert!(
        dh.contains("mt-mk-table")
            && dh.contains("Version <strong>2.25.0</strong>")
            && dh.contains("...</code>")
    );

    let ft_m = parse_layout_meta(
        "features:\n  - {title: Fast, text: Zero JS}\ncta:\n  label: Start\n  url: /start/\n",
        "feature",
    );
    let fh = render_layout_page(&page("Features", "", "", &nav), &ft_m, &[], &c, "");
    assert!(
        fh.contains("mt-mk-grid") && fh.contains("mt-mk-end") && fh.contains("href=\"/start/\"")
    );

    let lk_m = parse_layout_meta(
        "image: /avatar.png\nlinks:\n  - {label: Site, url: https://example.com/, new_window: true}\n",
        "links",
    );
    let lh = render_layout_page(&page("Links", "", "", &nav), &lk_m, &[], &c, "");
    assert!(
        lh.contains("mt-mk-avatar")
            && lh.contains("mt-mk-linklist")
            && lh.contains("rel=\"noopener noreferrer\"")
    );

    let pr_m = parse_layout_meta(
        "currency: \"$\"\nplans:\n  - name: Pro\n    monthly: \"20\"\n    yearly: \"200\"\n    recommended: true\n    features:\n      - Unlimited\n    cta:\n      label: Buy\n      url: /buy/\n",
        "pricing",
    );
    let ph = render_layout_page(&page("Pricing", "", "", &nav), &pr_m, &[], &c, "");
    assert!(
        ph.contains("modootoday-marketing.css") && ph.contains("modootoday/showcase/pricing.css")
    );
    assert!(
        ph.contains("mt-bill-m") && ph.contains("mt-bill-y") && ph.contains("mt-plan-recommended")
    );
    assert_strict_csp(&ph);
}

#[test]
fn detail_six_kinds_cover_fit_facts_audio_and_cta() {
    let nav = SiteNav::default();
    let c = cfg(".", ".");
    for l in ["detail", "project", "case-study", "job", "event", "episode"] {
        assert_eq!(extra_css_for_layout(l), &["modootoday-detail.css"]);
        assert!(!needs_jekyll_fallback_for(l, "Body", true));
    }
    let pm = parse_layout_meta(
        "kicker: Work\nimage:\n  path: /cov.png\n  alt: Cover\n  width: 640\n  height: 360\nclient: Acme\nrole: Lead\nyear: 2027\nstack: [Rust, CSS]\nlinks:\n  - {label: Repo, url: https://github.com/a/b}\n  - {label: Bad, url: javascript:alert(1)}\n",
        "project",
    );
    let ph = render_layout_page(&page("Proj", "Desc", "<p>Body</p>", &nav), &pm, &[], &c, "");
    assert!(ph.contains("mt-detail-project") && ph.contains("mt-detail-cover--fit"));
    assert!(
        ph.contains("mt-detail-tags")
            && ph.contains("mt-detail-links")
            && !ph.contains("javascript:")
    );
    assert_strict_csp(&ph);

    let jm = parse_layout_meta(
        "location: Remote\nemployment: [full_time]\nsalary:\n  min: 100\n  max: 150\n  currency: USD\n  unit: year\napply: /apply/\n",
        "job",
    );
    let jh = render_layout_page(&page("Eng", "", "", &nav), &jm, &[], &c, "");
    assert!(
        jh.contains("mt-detail-job")
            && jh.contains("100–150 USD / year")
            && jh.contains("href=\"/apply/\"")
    );

    let em = parse_layout_meta(
        "starts: 2027-02-01\nvenue: Hall\nonline: https://meet.example.com/\ntickets:\n  price: 0\n  url: /tix/\n",
        "event",
    );
    let eh = render_layout_page(&page("Conf", "", "", &nav), &em, &[], &c, "");
    assert!(eh.contains("mt-detail-event") && eh.contains("Free") && eh.contains("href=\"/tix/\""));

    let ep_m = parse_layout_meta(
        "season: 2\nepisode: 5\nduration: 42\naudio: /ep5.mp3\ntranscript: /ep5.txt\n",
        "episode",
    );
    let eph = render_layout_page(&page("Ep5", "", "", &nav), &ep_m, &[], &c, "");
    assert!(
        eph.contains("Season 2 · Episode 5")
            && eph.contains("<audio controls")
            && eph.contains("Transcript")
    );
    assert_strict_csp(&eph);
}

#[test]
fn directory_aliases_six_and_global_hero_with_image() {
    let nav = SiteNav::default();
    let c = cfg(".", ".");
    for (lay, preset, flt) in [
        ("events", "events", ""),
        ("integrations", "integrations", "category"),
        ("jobs", "jobs", "department"),
        ("portfolio", "portfolio", "tags"),
        ("sponsors", "sponsors", "tier"),
        ("team", "team", "group"),
    ] {
        assert_eq!(extra_css_for_layout(lay), &["modootoday-directory.css"]);
        let m = parse_layout_meta("items:\n  - {title: Item, url: /i/}\n", lay);
        let h = render_layout_page(&page("Dir", "", "", &nav), &m, &[], &c, "");
        assert!(h.contains(&format!("data-preset=\"{preset}\"")), "{lay}");
        if !flt.is_empty() {
            assert!(h.contains(&format!("data-filter=\"{flt}\"")), "{lay}");
        }
    }

    let native_hero = "hero:\n  title: Welcome\n  text: Fast\n  actions:\n    - {label: Go, url: /go/}\n  image:\n    path: /hero.png\n    alt: Banner\n    srcset: \"/hero-1x.png 1x, javascript:alert(1) 2x\"\n";
    let dyn_hero = "hero:\n  title: Fancy\n  visual: {c: chart}\n";
    assert!(hero_is_native(native_hero) && !hero_is_native(dyn_hero));
    assert!(!has_dynamic_front_matter_for(native_hero, "doc", true));
    assert!(has_dynamic_front_matter_for(dyn_hero, "doc", true));
    assert!(has_dynamic_front_matter_for(native_hero, "doc", false));

    let (src, dst) = (tmp_dir("hero-src"), tmp_dir("hero-dst"));
    fs::write(
        src.join("guide.md"),
        format!("---\nlayout: doc\ntitle: Guide\n{native_hero}---\nContent.\n"),
    )
    .unwrap();
    let bc = cfg(src.to_str().unwrap(), dst.to_str().unwrap());
    let rep = build_site(&bc).unwrap();
    assert_eq!(rep.stats.rendered_pages, 1);
    let html = fs::read_to_string(dst.join("guide/index.html")).unwrap();
    assert!(html.contains("class=\"mt-hero\"") && html.contains("class=\"mt-hero-media\""));
    assert!(html.contains("src=\"/hero.png\"") && html.contains("srcset=\"/hero-1x.png 1x\""));
    assert!(!html.contains("javascript:") && !html.contains("style="));
    // Non-home parity layout also renders native hero above main content; flow/nested dyn keys rejected.
    let dyn_flow = "hero: {title: X, visual: {c: chart}}\n";
    let dyn_nested = "hero:\n  image: {path: /a.png, script: x}\n";
    assert!(!hero_is_native(dyn_flow) && !hero_is_native(dyn_nested));
    assert!(!hero_is_native("hero: false\n"));
    let hub_m = parse_layout_meta(
        &format!("{native_hero}cards:\n  - {{title: C, url: /c/}}\n"),
        "hub",
    );
    let hub_h = render_layout_page(&page("Hub", "", "", &nav), &hub_m, &[], &c, "/a&b");
    assert!(
        hub_h.contains("class=\"mt-hero\"")
            && hub_h.contains("href=\"/a&amp;b/go/\"")
            && !hub_h.contains("&amp;amp;")
    );
    let mailto_form = parse_layout_meta("form:\n  action: mailto:hi@example.com\n", "contact");
    assert!(
        !render_layout_page(&page("C", "", "", &nav), &mailto_form, &[], &c, "")
            .contains("mt-mk-form")
    );
    let inline_cta = parse_layout_meta("plans:\n  - name: P\n    monthly: \"1\"\n    cta: {label: Go, url: /go/, new_window: true}\n", "pricing");
    assert!(
        render_layout_page(&page("Pr", "", "", &nav), &inline_cta, &[], &c, "")
            .contains("rel=\"noopener noreferrer\"")
    );
    let _ = (fs::remove_dir_all(&src), fs::remove_dir_all(&dst));
}
