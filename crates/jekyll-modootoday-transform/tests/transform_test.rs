use std::collections::BTreeMap;

use jekyll_modootoday_transform::{transform_html, transform_html_json, TransformRequest};

fn base_req(html: &str) -> TransformRequest {
    TransformRequest {
        html: html.to_owned(),
        badges: true,
        kbd: true,
        figure: true,
        code_annotations: false,
        code_line_numbers: false,
        paper_print: false,
        labels: BTreeMap::new(),
        icons: BTreeMap::new(),
        image_dims: BTreeMap::new(),
        baseurl: String::new(),
        page_url: String::new(),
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

#[test]
fn injects_image_dims_before_figures_and_handles_baseurl_and_skips() {
    let mut req = base_req(
        "<p><img src=\"/docs/assets/photo.png?v=2#hero\" alt=\"Photo\"></p>\n<p><em>Caption</em></p>\n\
         <p><img width=\"50\" src=\"/docs/assets/photo.png\" alt=\"HasW\"></p>\n\
         <p><img src=\"/docs/assets/photo.png\" height=\"50\" alt=\"HasH\"></p>\n\
         <p><img src='/docs/assets/logo.svg' decoding=\"sync\" alt=\"Logo\"></p>\n\
         <p><img data-src=\"/docs/assets/photo.png\" alt=\"DataOnly\"></p>\n\
         <p><img src=\"/docs2/assets/photo.png\" alt=\"WrongBase\"></p>\n\
         <p><img src=\"/docs/assets/zero.png\" alt=\"Zero\"></p>\n",
    );
    req.baseurl = "/docs/".into();
    req.image_dims
        .insert("/assets/photo.png".into(), [1200, 630]);
    req.image_dims.insert("/assets/logo.svg".into(), [240, 60]);
    req.image_dims.insert("/assets/zero.png".into(), [0, 100]);

    let res = transform_html(&req);
    assert!(res.changed);
    assert!(res.html.contains(
        "<figure class=\"mt-figure\"><img width=\"1200\" height=\"630\" decoding=\"async\" \
         src=\"/docs/assets/photo.png?v=2#hero\" alt=\"Photo\"><figcaption>Caption</figcaption></figure>"
    ));
    assert!(res
        .html
        .contains("<img width=\"50\" src=\"/docs/assets/photo.png\" alt=\"HasW\">"));
    assert!(res
        .html
        .contains("<img src=\"/docs/assets/photo.png\" height=\"50\" alt=\"HasH\">"));
    assert!(res
        .html
        .contains("<img width=\"240\" height=\"60\" src='/docs/assets/logo.svg' decoding=\"sync\" alt=\"Logo\">"));
    assert!(res
        .html
        .contains("<img data-src=\"/docs/assets/photo.png\" alt=\"DataOnly\">"));
    assert!(res
        .html
        .contains("<img src=\"/docs2/assets/photo.png\" alt=\"WrongBase\">"));
    assert!(res
        .html
        .contains("<img src=\"/docs/assets/zero.png\" alt=\"Zero\">"));
}

#[test]
fn image_dims_json_roundtrip_and_noop_when_absent() {
    let payload = r#"{"html":"<p><img src=\"/img/a.avif\" alt=\"A\"></p>","image_dims":{"/img/a.avif":[800,600]}}"#;
    let res = transform_html_json(payload).unwrap();
    assert!(res.changed);
    assert_eq!(
        res.html,
        "<p><img width=\"800\" height=\"600\" decoding=\"async\" src=\"/img/a.avif\" alt=\"A\"></p>"
    );

    let noop =
        transform_html_json(r#"{"html":"<p><img src=\"/img/a.avif\" alt=\"A\"></p>"}"#).unwrap();
    assert!(!noop.changed);
}

#[test]
fn resolves_relative_image_dims_against_page_url_and_skips_external() {
    let mut req = base_req(
        "<p><img src=\"../assets/images/docs-pipeline.svg\" alt=\"Pipe\"></p>\n\
         <p><img src=\"../../assets/images/diagram.svg\" alt=\"Diag\"></p>\n\
         <p><img src=\"../../../../../assets/images/diagram.svg\" alt=\"Clamp\"></p>\n\
         <p><img src=\"https://cdn.example/a.png\" alt=\"Ext\"></p>\n\
         <p><img src=\"data:image/png;base64,AA==\" alt=\"Data\"></p>\n",
    );
    req.page_url = "/papers/reading-on-paper/".into();
    req.image_dims
        .insert("/assets/images/docs-pipeline.svg".into(), [960, 360]);
    req.image_dims
        .insert("/assets/images/diagram.svg".into(), [800, 400]);

    let res = transform_html(&req);
    assert!(res.html.contains(
        "<img width=\"800\" height=\"400\" decoding=\"async\" src=\"../../assets/images/diagram.svg\" alt=\"Diag\">"
    ));
    assert!(res.html.contains(
        "<img width=\"800\" height=\"400\" decoding=\"async\" src=\"../../../../../assets/images/diagram.svg\" alt=\"Clamp\">"
    ));
    assert!(res
        .html
        .contains("<img src=\"https://cdn.example/a.png\" alt=\"Ext\">"));
    assert!(res
        .html
        .contains("<img src=\"data:image/png;base64,AA==\" alt=\"Data\">"));

    let mut guide_req =
        base_req("<p><img src=\"../assets/images/docs-pipeline.svg\" alt=\"Pipe\"></p>");
    guide_req.page_url = "/guide/".into();
    guide_req.image_dims = req.image_dims.clone();
    assert!(transform_html(&guide_req).html.contains(
        "<img width=\"960\" height=\"360\" decoding=\"async\" src=\"../assets/images/docs-pipeline.svg\" alt=\"Pipe\">"
    ));
}
