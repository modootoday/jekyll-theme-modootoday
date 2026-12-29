use std::collections::BTreeMap;

use jekyll_modootoday_transform::code_annotations::transform_code_dx;
use jekyll_modootoday_transform::code_word::{escape_once, highlight_words};
use jekyll_modootoday_transform::{transform_html, transform_html_json, TransformRequest};

fn req_dx(html: &str, code_annotations: bool, code_line_numbers: bool) -> TransformRequest {
    TransformRequest {
        html: html.to_owned(),
        badges: false,
        kbd: false,
        figure: false,
        code_annotations,
        code_line_numbers,
        paper_print: false,
        labels: BTreeMap::new(),
        icons: BTreeMap::new(),
        image_dims: BTreeMap::new(),
        baseurl: String::new(),
        page_url: String::new(),
    }
}

#[test]
fn disabled_by_default_is_exact_no_op() {
    let raw = "<pre class=\"highlight\"><code>// [!code title:app.ts]\n// [!code word:const]\nconst a = 1;\n</code></pre>";
    let res = transform_html(&req_dx(raw, false, false));
    assert!(!res.changed);
    assert_eq!(res.html, raw);

    let json = serde_json::json!({ "html": raw }).to_string();
    let jres = transform_html_json(&json).unwrap();
    assert!(!jres.changed);
    assert_eq!(jres.html, raw);
}

#[test]
fn code_line_numbers_wraps_lines_and_is_idempotent() {
    let raw = "<pre class=\"highlight\" tabindex=\"0\" data-mt-line=\"2\"><code>const a = 1;\nconst b = 2;\n</code></pre>";
    let json = serde_json::json!({ "html": raw, "code_line_numbers": true }).to_string();
    let res = transform_html_json(&json).unwrap();
    assert!(res.changed);
    assert_eq!(
        res.html,
        "<pre class=\"highlight mt-code-lines\" tabindex=\"0\" data-mt-line=\"2\"><code><span class=\"mt-cl\">const a = 1;</span>\n<span class=\"mt-cl\">const b = 2;</span>\n</code></pre>"
    );

    let again = transform_code_dx(&res.html, false, true);
    assert_eq!(again, res.html);

    let empty = "<pre class=\"highlight\"><code></code></pre>";
    assert_eq!(
        transform_code_dx(empty, false, true),
        "<pre class=\"highlight mt-code-lines\"><code></code></pre>"
    );
}

#[test]
fn title_directive_plain_rouge_brackets_and_xss_escaping() {
    let plain = "<pre class=\"highlight\"><code>// [!code title:pages/[id].tsx]\nexport default 1;</code></pre>";
    assert_eq!(
        transform_code_dx(plain, true, false),
        "<div class=\"mt-code-title\" role=\"presentation\">pages/[id].tsx</div><pre class=\"highlight\"><code>export default 1;</code></pre>"
    );

    let inline = "<pre class=\"highlight\"><code><span class=\"kd\">const</span> <span class=\"nx\">x</span> = 1; <span class=\"c1\">// [!code title:app.js]</span>\nlet y = 2;</code></pre>";
    let iout = transform_code_dx(inline, true, false);
    assert_eq!(
        iout,
        "<div class=\"mt-code-title\" role=\"presentation\">app.js</div><pre class=\"highlight\"><code><span class=\"kd\">const</span> <span class=\"nx\">x</span> = 1;\nlet y = 2;</code></pre>"
    );

    let xss = "<pre class=\"highlight\"><code>// [!code title:<script>alert(\"x\")</script> & 'y']\nok</code></pre>";
    let xout = transform_code_dx(xss, true, false);
    assert!(xout.contains("<div class=\"mt-code-title\" role=\"presentation\">&lt;script&gt;alert(&quot;x&quot;)&lt;/script&gt; &amp; &#39;y&#39;</div>"));
    assert!(!xout.contains("<script>"));

    let escaped = "<pre class=\"highlight\"><code><span class=\"c1\">// [!code title:&lt;img src=x onerror=alert(1)&gt;]</span>\nok</code></pre>";
    let eout = transform_code_dx(escaped, true, false);
    assert!(eout.contains("&lt;img src=x onerror=alert(1)&gt;"));
    assert!(!eout.contains("<img"));

    let line2 = "<pre class=\"highlight\"><code>first\n// [!code title:ignored.js]</code></pre>";
    assert_eq!(transform_code_dx(line2, true, false), line2);

    assert_eq!(
        escape_once("a & b &amp; c &#39; &#x27;"),
        "a &amp; b &amp; c &#39; &#x27;"
    );
}

#[test]
fn word_highlight_skips_tags_entities_and_nests() {
    let raw = [
        "<pre class=\"highlight\"><code><span class=\"c1\">// [!code word:class]</span>",
        "<span class=\"c1\">// [!code word:lt]</span>",
        "<span class=\"c1\">// [!code word:foo]</span>",
        "<span class=\"c1\">// [!code word:foobar]</span>",
        "<span class=\"kd\">const</span> <span class=\"nx\">class</span> = <span class=\"s2\">&quot;lt &lt;div&gt; foobar foo&quot;</span>;</code></pre>",
    ]
    .join("\n");
    let out = transform_code_dx(&raw, true, false);
    assert_eq!(
        out,
        "<pre class=\"highlight\"><code><span class=\"kd\">const</span> <span class=\"nx\"><mark class=\"mt-cw\">class</mark></span> = <span class=\"s2\">&quot;<mark class=\"mt-cw\">lt</mark> &lt;div&gt; <mark class=\"mt-cw\">foobar</mark> <mark class=\"mt-cw\">foo</mark>&quot;</span>;</code></pre>"
    );

    let self_ref = "<pre class=\"highlight\"><code>// [!code word:mark]\n// [!code word:mt-cw]\nconst mark = \"mt-cw\";</code></pre>";
    assert_eq!(
        transform_code_dx(self_ref, true, false),
        "<pre class=\"highlight\"><code>const <mark class=\"mt-cw\">mark</mark> = \"<mark class=\"mt-cw\">mt-cw</mark>\";</code></pre>"
    );

    let entity_split = highlight_words("foo&amp;bar", &["foo&".into()]);
    assert_eq!(entity_split, "foo&amp;bar");

    let full_entity = highlight_words("&lt;div&gt;", &["&lt;div&gt;".into()]);
    assert_eq!(full_entity, "<mark class=\"mt-cw\">&lt;div&gt;</mark>");
}

#[test]
fn combined_title_word_markers_focus_and_line_numbers() {
    let raw = [
        "<pre class=\"highlight\"><code>// [!code title:demo.js]",
        "// [!code word:code]",
        "const code = 1; // [!code ++]",
        "return code; // [!code focus]</code></pre>",
    ]
    .join("\n");
    let out = transform_code_dx(&raw, true, true);
    assert_eq!(
        out,
        "<div class=\"mt-code-title\" role=\"presentation\">demo.js</div><pre class=\"highlight mt-code-lines mt-code-focus\"><code><span class=\"mt-cl mt-cl-add\">const <mark class=\"mt-cw\">code</mark> = 1;</span>\n<span class=\"mt-cl mt-cl-focus\">return <mark class=\"mt-cw\">code</mark>;</span></code></pre>"
    );
}

#[test]
fn all_comment_syntaxes_and_unicode_word_highlight() {
    let cases = [
        ("<pre class=\"highlight\"><code># [!code title:a.py]\n# [!code word:값]\n값 = 1</code></pre>", "a.py", "값"),
        ("<pre class=\"highlight\"><code>-- [!code title:q.sql]\n-- [!code word:x]\nSELECT x;</code></pre>", "q.sql", "x"),
        ("<pre class=\"highlight\"><code>/* [!code title:a.css] */\n/* [!code word:x] */\n.x {}</code></pre>", "a.css", "x"),
        ("<pre class=\"highlight\"><code>&lt;!-- [!code title:a.html] --&gt;\n&lt;!-- [!code word:x] --&gt;\n&lt;p&gt;x&lt;/p&gt;</code></pre>", "a.html", "x"),
    ];
    for (raw, title, word) in cases {
        let out = transform_code_dx(raw, true, false);
        assert!(out.contains(&format!(
            "<div class=\"mt-code-title\" role=\"presentation\">{title}</div>"
        )));
        assert!(out.contains(&format!("<mark class=\"mt-cw\">{word}</mark>")));
        assert!(!out.contains("[!code "));
    }
}

#[test]
fn prewrapped_mt_cl_with_word_directive_does_not_double_wrap() {
    let raw = "<pre class=\"highlight mt-code-lines\"><code><span class=\"mt-cl\">// [!code word:tok]</span>\n<span class=\"mt-cl mt-cl-add\">let tok = 1;</span></code></pre>";
    let out = transform_code_dx(raw, true, true);
    assert!(out.contains(
        "<span class=\"mt-cl mt-cl-add\">let <mark class=\"mt-cw\">tok</mark> = 1;</span>"
    ));
    assert!(!out.contains("<span class=\"mt-cl\"><span class=\"mt-cl"));
    assert!(!out.contains("[!code "));
}

#[test]
fn start_directive_parity_combos_and_invalid_values() {
    let basic = "<pre class=\"highlight\"><code>// [!code start:42]\nconst a = 1;\nconst b = 2;\n</code></pre>";
    assert_eq!(
        transform_code_dx(basic, true, false),
        "<pre class=\"highlight mt-code-lines\"><code><span class=\"mt-cl\" data-mt-ln=\"42\">const a = 1;</span>\n<span class=\"mt-cl\" data-mt-ln=\"43\">const b = 2;</span>\n</code></pre>"
    );
    assert_eq!(transform_code_dx(basic, false, false), basic);
    assert!(transform_code_dx(basic, false, true).contains("// [!code start:42]"));
    assert!(!transform_code_dx(basic, false, true).contains("data-mt-ln"));

    let combo_a = [
        "<pre class=\"highlight\"><code>// [!code title:demo.js]",
        "// [!code start:42]",
        "// [!code word:code]",
        "const code = 1; // [!code ++]",
        "return code;</code></pre>",
    ]
    .join("\n");
    let combo_b = [
        "<pre class=\"highlight\"><code>// [!code start:42]",
        "// [!code title:demo.js]",
        "// [!code word:code]",
        "const code = 1; // [!code ++]",
        "return code;</code></pre>",
    ]
    .join("\n");
    let expected_combo = "<div class=\"mt-code-title\" role=\"presentation\">demo.js</div><pre class=\"highlight mt-code-lines\"><code><span class=\"mt-cl mt-cl-add\" data-mt-ln=\"42\">const <mark class=\"mt-cw\">code</mark> = 1;</span>\n<span class=\"mt-cl\" data-mt-ln=\"43\">return <mark class=\"mt-cw\">code</mark>;</span></code></pre>";
    assert_eq!(transform_code_dx(&combo_a, true, true), expected_combo);
    assert_eq!(transform_code_dx(&combo_b, true, true), expected_combo);

    let prewrapped = "<pre class=\"highlight mt-code-lines\"><code><span class=\"mt-cl\">// [!code start:10]</span>\n<span class=\"mt-cl mt-cl-add\">let x = 1;</span></code></pre>";
    assert_eq!(
        transform_code_dx(prewrapped, true, true),
        "<pre class=\"highlight mt-code-lines\"><code><span class=\"mt-cl mt-cl-add\" data-mt-ln=\"10\">let x = 1;</span></code></pre>"
    );
    let rerun = "<pre class=\"highlight mt-code-lines\"><code><span class=\"mt-cl mt-cl-add\" data-mt-ln=\"42\">// [!code start:10]</span>\n<span class=\"mt-cl mt-cl-add\" data-mt-ln=\"43\">let x = 1;</span></code></pre>";
    assert_eq!(
        transform_code_dx(rerun, true, true),
        "<pre class=\"highlight mt-code-lines\"><code><span class=\"mt-cl mt-cl-add\" data-mt-ln=\"10\">let x = 1;</span></code></pre>"
    );

    for bad in ["0", "-1", "abc", "1000000", "042", "12.5", "+5"] {
        let raw = format!("<pre class=\"highlight\"><code>// [!code start:{bad}]\nx</code></pre>");
        let out = transform_code_dx(&raw, true, false);
        assert_eq!(out, raw, "expected rejection for {bad}");
    }
    for ok in ["1", "999999"] {
        let raw = format!("<pre class=\"highlight\"><code>// [!code start:{ok}]\nx</code></pre>");
        assert_eq!(
            transform_code_dx(&raw, true, false),
            format!("<pre class=\"highlight mt-code-lines\"><code><span class=\"mt-cl\" data-mt-ln=\"{ok}\">x</span></code></pre>")
        );
    }
    let after_code =
        "<pre class=\"highlight\"><code>first\n// [!code start:42]\nsecond</code></pre>";
    assert_eq!(transform_code_dx(after_code, true, false), after_code);

    let rouge_start = "<pre class=\"highlight\"><code><span class=\"c1\">// [!code start:7]</span>\nlet x = 1;</code></pre>";
    assert_eq!(
        transform_code_dx(rouge_start, true, false),
        "<pre class=\"highlight mt-code-lines\"><code><span class=\"mt-cl\" data-mt-ln=\"7\">let x = 1;</span></code></pre>"
    );
}
