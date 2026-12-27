use jekyll_modootoday_render::{
    is_supported_component, parse_sections_yaml, render_page_sections, render_sections, SectionSpec,
};

fn sec(c: Option<&str>, name: Option<&str>) -> SectionSpec {
    SectionSpec {
        component: c.map(str::to_owned),
        name: name.map(str::to_owned),
        ..SectionSpec::default()
    }
}

#[test]
fn empty_sections_wrap_in_prose() {
    assert_eq!(
        render_sections("<p>Hello</p>", &[]),
        "<div class=\"mt-prose\"><p>Hello</p></div>"
    );
}

#[test]
fn callout_section_wraps_with_mt_c_callout() {
    let body = "<h1 id=\"top\">Title</h1>\n\n<p>Lead paragraph.</p>\n\
                <h2 id=\"notice\">Notice</h2>\n\
                <blockquote class=\"mt-callout mt-callout-note\" data-variant=\"note\" role=\"note\">\
                <p>Keep it strict.</p></blockquote>";
    let html = render_sections(body, &[sec(Some("callout"), Some("notice"))]);
    assert_eq!(
        html,
        "<section class=\"mt-hero\"><h1 id=\"top\">Title</h1>\n\n<p class=\"mt-hero-lead\">Lead paragraph.</p></section>\
         <section class=\"mt-section mt-c-callout\" data-section=\"notice\" data-c=\"callout\">\n\
         <h2 id=\"notice\">Notice</h2>\n\
         <blockquote class=\"mt-callout mt-callout-note\" data-variant=\"note\" role=\"note\">\
         <p>Keep it strict.</p></blockquote></section>"
    );
}

#[test]
fn cards_and_features_strip_bold_title_separators() {
    let body = "<h1 id=\"top\">Docs</h1>\n\
                <h2 id=\"feat\">Features</h2>\n<ul>\n\
                <li><strong>Fast</strong> — sub-ms builds</li>\n\
                <li><strong>Safe</strong> – strict CSP</li>\n\
                <li><strong>Clean</strong> - tiny JS</li>\n\
                <li><strong>Typed</strong>: keeps: later colon</li>\n\
                <li><strong>속도</strong>：  빠른 빌드</li>\n\
                <li><strong>Plain</strong> stays intact</li>\n\
                <li><strong>Unclosed</li><li><strong>Next</strong>: ok</li>\n\
                </ul>";
    for comp in ["cards", "features"] {
        let mut s = sec(Some(comp), Some("grid"));
        s.cols = Some(3);
        s.badge = Some("bottom".into());
        let html = render_sections(body, &[s]);
        assert!(html.contains(
            "<section class=\"mt-hero mt-hero-plain\"><h1 id=\"top\">Docs</h1></section>"
        ));
        assert!(html.contains(
            "<section class=\"mt-section mt-c-features mt-cols-3 mt-badge-bottom\" data-section=\"grid\" data-c=\"features\">"
        ));
        assert!(html.contains("<li><strong>Fast</strong> sub-ms builds</li>"));
        assert!(html.contains("<li><strong>Safe</strong> strict CSP</li>"));
        assert!(html.contains("<li><strong>Clean</strong> tiny JS</li>"));
        assert!(html.contains("<li><strong>Typed</strong> keeps: later colon</li>"));
        assert!(html.contains("<li><strong>속도</strong> 빠른 빌드</li>"));
        assert!(html.contains("<li><strong>Plain</strong> stays intact</li>"));
        assert!(html.contains("<li><strong>Unclosed</li><li><strong>Next</strong> ok</li>"));
    }
}

#[test]
fn steps_section_preserves_ordered_list_structure() {
    let body = "<h1 id=\"top\">Start</h1>\n\
                <h2 id=\"steps\">Steps</h2>\n\
                <ol>\n<li>Install</li>\n<li>Build</li>\n<li>Deploy</li>\n</ol>";
    let html = render_sections(body, &[sec(Some("steps"), Some("setup"))]);
    assert_eq!(
        html,
        "<section class=\"mt-hero mt-hero-plain\"><h1 id=\"top\">Start</h1></section>\
         <section class=\"mt-section mt-c-steps\" data-section=\"setup\" data-c=\"steps\">\n\
         <h2 id=\"steps\">Steps</h2>\n\
         <ol>\n<li>Install</li>\n<li>Build</li>\n<li>Deploy</li>\n</ol></section>"
    );
}

#[test]
fn faq_transforms_h3_into_details_matching_liquid() {
    let body = "<h1 id=\"top\">Help</h1>\n\
                <h2 id=\"faq\">FAQ</h2>\n<p>Intro text.</p>\n\
                <h3 id=\"free\">Free?</h3>\n<p>Yes.</p>\n\
                <h3 id=\"scale\">Scale?</h3>\n<p>Yes, 100k pages.</p>";
    let default_html = render_sections(body, &[sec(Some("faq"), Some("faq"))]);
    assert_eq!(
        default_html,
        "<section class=\"mt-hero mt-hero-plain\"><h1 id=\"top\">Help</h1></section>\
         <section class=\"mt-section mt-c-faq\" data-section=\"faq\" data-c=\"faq\">\n\
         <h2 id=\"faq\">FAQ</h2>\n<p>Intro text.</p>\n\
         <details class=\"mt-details\"><summary><h3 id=\"free\">Free?</h3></summary>\n<p>Yes.</p></details>\n\
         <details class=\"mt-details\"><summary><h3 id=\"scale\">Scale?</h3></summary>\n<p>Yes, 100k pages.</p></details></section>"
    );

    let mut excl = sec(Some("faq"), Some("My FAQ"));
    excl.exclusive = Some("true".into());
    let excl_html = render_sections(body, &[excl]);
    assert!(excl_html.contains("<details class=\"mt-details\" name=\"mt-x-my-faq\">"));

    let mut group = sec(Some("faq"), None);
    group.exclusive = Some("shared\"g".into());
    let group_html = render_sections(body, &[group]);
    assert!(group_html.contains("data-section=\"0\""));
    assert!(group_html.contains("<details class=\"mt-details\" name=\"mt-x-shared&quot;g\">"));
}

#[test]
fn mixed_plain_and_native_sections_with_footnotes() {
    let body = "<h1 id=\"t\">Guide</h1>\n<p>Summary.</p>\n\
                <h2 id=\"intro\">Intro</h2>\n<p>Plain copy.</p>\n\
                <h2 id=\"why\">Why</h2>\n<ul><li><strong>Zero</strong>: deps</li></ul>\n\
                <h2 id=\"q\">Questions</h2>\n<h3 id=\"a\">How?</h3>\n<p>Fast.</p>\n\
                <div class=\"footnotes\"><ol><li>Note</li></ol></div>";
    let yaml = "title: Guide\nsections: [intro, {c: cards, name: why}, {c: faq, name: q}]\n";
    let html = render_page_sections(body, yaml);
    assert!(html.contains("<p class=\"mt-hero-lead\">Summary.</p>"));
    assert!(html.contains(
        "<section class=\"mt-section\" data-section=\"intro\">\n<h2 id=\"intro\">Intro</h2>"
    ));
    assert!(html
        .contains("class=\"mt-section mt-c-features\" data-section=\"why\" data-c=\"features\""));
    assert!(html.contains("<li><strong>Zero</strong> deps</li>"));
    assert!(html.contains("<details class=\"mt-details\"><summary><h3 id=\"a\">How?</h3></summary>\n<p>Fast.</p></details>"));
    assert!(html.ends_with(
        "\n<div class=\"mt-endnotes\"><div class=\"footnotes\"><ol><li>Note</li></ol></div></div>"
    ));
}

#[test]
fn yaml_parser_and_fallback_guard() {
    assert!(["callout", "cards", "features", "steps", "faq"]
        .into_iter()
        .all(is_supported_component));
    assert!(!is_supported_component("chart"));

    let block = "title: T\nsections:\n  - plain\n  - c: faq\n    name: f\n    exclusive: true\n  - {c: steps, name: s}\n";
    let specs = parse_sections_yaml(block).unwrap();
    assert_eq!(specs.len(), 3);
    assert_eq!(specs[0].name.as_deref(), Some("plain"));
    assert_eq!(specs[1].component.as_deref(), Some("faq"));
    assert_eq!(specs[1].exclusive.as_deref(), Some("true"));
    assert_eq!(specs[2].component.as_deref(), Some("steps"));

    let unsupported = "<h2 id=\"c\">Chart</h2>\n<p>Data</p>";
    assert_eq!(
        render_page_sections(unsupported, "sections: [{c: chart, name: c}]\n"),
        unsupported
    );
    assert_eq!(
        render_page_sections(unsupported, "sections: [a, b]\n"),
        unsupported
    );
}
