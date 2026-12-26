use std::collections::BTreeMap;

use jekyll_modootoday_transform::{transform_html, transform_html_json, TransformRequest};

fn base_req(html: &str) -> TransformRequest {
    TransformRequest {
        html: html.to_owned(),
        badges: true,
        kbd: true,
        figure: true,
        paper_print: false,
        labels: BTreeMap::new(),
        icons: BTreeMap::new(),
    }
}

#[test]
fn converts_alerts_with_custom_labels_and_icons_and_skips_unknown() {
    let mut req = base_req(
        "<blockquote>\n  <p>[!note]\n  Body line.</p>\n</blockquote>\n\
         <blockquote>\n  <p>[!WARNING]</p>\n  <p>Watch out.</p>\n</blockquote>\n\
         <blockquote>\n  <p>[!TIP]<br />\n  Handy tip.</p>\n</blockquote>\n\
         <blockquote>\n  <p>[!UNKNOWN]\n  Stay raw.</p>\n</blockquote>\n\
         <blockquote>\n  <p>[!NOTE] trailing text</p>\n</blockquote>\n",
    );
    req.labels.insert("callout_note".into(), "참고".into());
    req.icons.insert("note".into(), "<svg/>".into());

    let res = transform_html(&req);
    assert!(res.changed);
    assert!(res
        .html
        .contains("class=\"mt-callout mt-callout-note\" data-variant=\"note\" role=\"note\""));
    assert!(res
        .html
        .contains("<p class=\"mt-callout-title\"><svg/>참고</p>"));
    assert!(res.html.contains("class=\"mt-callout mt-callout-warning\""));
    assert!(res.html.contains("class=\"mt-callout mt-callout-tip\""));
    assert!(res.html.contains("[!UNKNOWN]"));
    assert!(res.html.contains("[!NOTE] trailing text"));
}

#[test]
fn converts_status_tag_badges_and_kbd_and_escapes_html() {
    let mut req = base_req(
        "<p><code class=\"language-plaintext highlighter-rouge\">status:available</code> \
         <code>status:planned</code> <code>tag:v2.5</code> <code>tag:bad word</code> \
         <code>kbd:Ctrl+K</code> <code>kbd:a b</code></p>",
    );
    req.labels
        .insert("status_available".into(), "Available".into());

    let res = transform_html(&req);
    assert!(res.changed);
    assert!(res.html.contains(
        "<span class=\"mt-badge mt-badge-available\" data-variant=\"available\">Available</span>"
    ));
    assert!(res.html.contains(
        "<span class=\"mt-badge mt-badge-planned\" data-variant=\"planned\">Planned</span>"
    ));
    assert!(res
        .html
        .contains("<span class=\"mt-badge mt-badge-tag\" data-variant=\"tag\">v2.5</span>"));
    assert!(res.html.contains("<code>tag:bad word</code>"));
    assert!(res
        .html
        .contains("<kbd class=\"mt-kbd\"><kbd>Ctrl</kbd>+<kbd>K</kbd></kbd>"));
    assert!(res.html.contains("<code>kbd:a b</code>"));
}

#[test]
fn converts_raster_and_svg_figures_and_honors_paper_print() {
    let mut req = base_req(
        "<p><img src=\"/img/photo.png\" alt=\"Photo\"></p>\n<p><em>A photo</em></p>\n\
         <p><img src=\"/img/arch.svg?v=1\" alt=\"Arch\"></p>\n<p><em>Architecture</em></p>\n\
         <p><img src=\"/img/plain.png\" alt=\"No cap\"></p>\n",
    );
    req.paper_print = true;
    req.labels.insert("diagram_label".into(), "Diagram".into());
    req.labels.insert("print_figure".into(), "Figure".into());
    req.labels
        .insert("region_named".into(), "[label], [name]".into());

    let res = transform_html(&req);
    assert!(res.changed);
    assert!(res.html.contains("<figure class=\"mt-figure\"><img src=\"/img/photo.png\" alt=\"Photo\"><figcaption data-fig-label=\"Figure\">A photo</figcaption></figure>"));
    assert!(res.html.contains("<figure class=\"mt-figure mt-figure-svg mt-figure-fluid\"><div class=\"mt-figure-scroll\" tabindex=\"0\" role=\"region\" aria-label=\"Diagram, Architecture\">"));
    assert!(res
        .html
        .contains("<p><img src=\"/img/plain.png\" alt=\"No cap\"></p>"));
}

#[test]
fn minimal_json_request_and_no_op_flag() {
    let res = transform_html_json("{\"html\":\"<p>Plain text.</p>\"}").unwrap();
    assert!(!res.changed);
    assert_eq!(res.html, "<p>Plain text.</p>");
}

#[test]
fn handles_crlf_alerts_strict_badges_and_empty_kbd_segments() {
    let req = base_req(
        "<blockquote>\r\n  <p>[!NOTE]\r\n  CRLF indented.</p>\r\n</blockquote>\r\n\
         <blockquote>\r\n<p>[!CAUTION]\r\nCRLF compact.</p>\r\n</blockquote>\r\n\
         <blockquote>\r\n  <p>[!TIP]</p>\r\n  <p>Separate p.</p>\r\n</blockquote>\r\n\
         <p><code>tag:ok_1-2.3</code> <code>tag:bad&lt;script&gt;</code> \
         <code>tag:a&amp;b</code> <code>tag:foo/bar</code> <code>tag:</code> \
         <code>tag:a'b\"c</code> <code>tag:semi;colon</code></p>\r\n\
         <p><code>kbd:Ctrl++</code> <code>kbd:+K</code> <code>kbd:Ctrl++Shift++</code> \
         <code>kbd:++</code> <code>kbd:+</code></p>",
    );
    let res = transform_html(&req);
    assert!(res.changed);
    assert!(res.html.contains("mt-callout-note"));
    assert!(res.html.contains("CRLF indented."));
    assert!(res.html.contains("mt-callout-caution"));
    assert!(res.html.contains("CRLF compact."));
    assert!(res.html.contains("mt-callout-tip"));
    assert!(res.html.contains("Separate p."));
    assert!(res
        .html
        .contains("<span class=\"mt-badge mt-badge-tag\" data-variant=\"tag\">ok_1-2.3</span>"));
    for raw in [
        "<code>tag:bad&lt;script&gt;</code>",
        "<code>tag:a&amp;b</code>",
        "<code>tag:foo/bar</code>",
        "<code>tag:</code>",
        "<code>tag:a'b\"c</code>",
        "<code>tag:semi;colon</code>",
    ] {
        assert!(res.html.contains(raw), "expected raw badge: {raw}");
    }
    assert!(res
        .html
        .contains("<kbd class=\"mt-kbd\"><kbd>Ctrl</kbd></kbd>"));
    assert!(res
        .html
        .contains("<kbd class=\"mt-kbd\"><kbd>K</kbd></kbd>"));
    assert!(res
        .html
        .contains("<kbd class=\"mt-kbd\"><kbd>Ctrl</kbd>+<kbd>Shift</kbd></kbd>"));
    assert!(res.html.contains("<code>kbd:++</code>"));
    assert!(res.html.contains("<code>kbd:+</code>"));
}
