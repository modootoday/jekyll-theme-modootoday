use std::collections::BTreeMap;

use jekyll_modootoday_transform::code_annotations::transform_code_annotations;
use jekyll_modootoday_transform::{transform_html, transform_html_json, TransformRequest};

fn req_with(html: &str, code_annotations: bool) -> TransformRequest {
    TransformRequest {
        html: html.to_owned(),
        badges: false,
        kbd: false,
        figure: false,
        code_annotations,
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
fn disabled_by_default_in_runner_and_json() {
    let raw = "<pre class=\"highlight\"><code>const a = 1; // [!code ++]\n</code></pre>";
    let res = transform_html(&req_with(raw, false));
    assert!(!res.changed);
    assert_eq!(res.html, raw);

    let json = serde_json::json!({ "html": raw }).to_string();
    let jres = transform_html_json(&json).unwrap();
    assert!(!jres.changed);
    assert_eq!(jres.html, raw);

    let on_json = serde_json::json!({ "html": raw, "code_annotations": true }).to_string();
    let on_res = transform_html_json(&on_json).unwrap();
    assert!(on_res.changed);
    assert!(on_res
        .html
        .contains("<span class=\"mt-cl mt-cl-add\">const a = 1;</span>"));
}

#[test]
fn plain_all_four_markers_and_focus_class() {
    let raw = [
        "<pre class=\"highlight\"><code>const a = 1; // [!code ++]",
        "const b = 2; // [!code --]",
        "const c = 3; // [!code highlight]",
        "const d = 4; // [!code focus]",
        "const e = 5;</code></pre>",
    ]
    .join("\n");
    let out = transform_code_annotations(&raw);
    assert!(out.starts_with("<pre class=\"highlight mt-code-focus\"><code>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-add\">const a = 1;</span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-del\">const b = 2;</span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-hl\">const c = 3;</span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-focus\">const d = 4;</span>"));
    assert!(out.contains("<span class=\"mt-cl\">const e = 5;</span>"));
    assert!(!out.contains("[!code "));
}

#[test]
fn non_focus_block_omits_mt_code_focus_and_supports_pre_attrs() {
    let raw = "<pre class=\"highlight\" tabindex=\"0\" data-mt-line=\"2\"><code>a = 1 # [!code ++]\nb = 2\n</code></pre>";
    let out = transform_code_annotations(raw);
    assert_eq!(
        out,
        "<pre class=\"highlight\" tabindex=\"0\" data-mt-line=\"2\"><code><span class=\"mt-cl mt-cl-add\">a = 1</span>\n<span class=\"mt-cl\">b = 2</span>\n</code></pre>"
    );
    assert!(!out.contains("mt-code-focus"));
}

#[test]
fn rouge_comments_preserve_syntax_spans() {
    let raw = [
        "<pre class=\"highlight\"><code><span class=\"kd\">const</span> <span class=\"nx\">a</span> <span class=\"o\">=</span> <span class=\"mi\">1</span><span class=\"p\">;</span> <span class=\"c1\">// [!code ++]</span>",
        "<span class=\"n\">x</span> <span class=\"o\">=</span> <span class=\"mi\">2</span> <span class=\"c\"># [!code --]</span>",
        "<span class=\"k\">SELECT</span> <span class=\"mi\">1</span><span class=\"p\">;</span> <span class=\"c1\">-- [!code highlight]</span>",
        "<span class=\"nt\">p</span> <span class=\"p\">{</span> <span class=\"nl\">color</span><span class=\"p\">:</span> <span class=\"no\">red</span><span class=\"p\">;</span> <span class=\"p\">}</span> <span class=\"cm\">/* [!code focus] */</span>",
        "<span class=\"nt\">&lt;div&gt;</span>hi<span class=\"nt\">&lt;/div&gt;</span> <span class=\"cd\">&lt;!-- [!code ++] --&gt;</span>",
        "<span class=\"s1\">'plain'</span> <span class=\"cs\"><!-- [!code --] --></span>",
        "<span class=\"cp\">// [!code highlight]</span>",
        "<span class=\"ch\"># [!code ++]</span>",
        "</code></pre>",
    ]
    .join("\n");
    let out = transform_code_annotations(&raw);
    assert!(out.starts_with("<pre class=\"highlight mt-code-focus\"><code>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-add\"><span class=\"kd\">const</span> <span class=\"nx\">a</span> <span class=\"o\">=</span> <span class=\"mi\">1</span><span class=\"p\">;</span></span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-del\"><span class=\"n\">x</span> <span class=\"o\">=</span> <span class=\"mi\">2</span></span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-hl\"><span class=\"k\">SELECT</span> <span class=\"mi\">1</span><span class=\"p\">;</span></span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-focus\"><span class=\"nt\">p</span> <span class=\"p\">{</span> <span class=\"nl\">color</span><span class=\"p\">:</span> <span class=\"no\">red</span><span class=\"p\">;</span> <span class=\"p\">}</span></span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-add\"><span class=\"nt\">&lt;div&gt;</span>hi<span class=\"nt\">&lt;/div&gt;</span></span>"));
    assert!(
        out.contains("<span class=\"mt-cl mt-cl-del\"><span class=\"s1\">'plain'</span></span>")
    );
    assert!(out.contains("<span class=\"mt-cl mt-cl-hl\"></span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-add\"></span>"));
    assert!(!out.contains("[!code "));
}

#[test]
fn plain_comment_syntaxes_hash_sql_block_html() {
    let raw = [
        "<pre class=\"highlight\"><code>a = 1 # [!code ++]",
        "SELECT 1; -- [!code --]",
        "color: red; /* [!code highlight] */",
        "<div>x</div> <!-- [!code ++] -->",
        "&lt;p&gt;y&lt;/p&gt; &lt;!-- [!code focus] --&gt;</code></pre>",
    ]
    .join("\n");
    let out = transform_code_annotations(&raw);
    assert!(out.contains("<span class=\"mt-cl mt-cl-add\">a = 1</span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-del\">SELECT 1;</span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-hl\">color: red;</span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-add\"><div>x</div></span>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-focus\">&lt;p&gt;y&lt;/p&gt;</span>"));
    assert!(!out.contains("[!code "));
}

#[test]
fn ignores_strings_extra_text_unknown_and_non_highlight_blocks() {
    let raw = [
        "<pre class=\"highlight\"><code>const s = \"// [!code ++]\";",
        "<span class=\"s2\">\"// [!code ++]\"</span>",
        "// note [!code ++]",
        "// [!code unknown]",
        "/*/*/</code></pre>",
    ]
    .join("\n");
    assert_eq!(transform_code_annotations(&raw), raw);

    let other = "<pre class=\"highlighter\"><code>a = 1 // [!code ++]</code></pre>";
    assert_eq!(transform_code_annotations(other), other);
}

#[test]
fn multiple_blocks_blank_trailing_lines_crlf_and_unicode() {
    let raw = [
        "<pre class=\"highlight\"><code>plain</code></pre>",
        "<pre class=\"highlight\"><code>한글 = 1 # [!code ++]\r",
        "다음 = 2\r\n</code></pre>",
        "<pre class=\"highlight\"><code>keep = 1 // [!code focus]\n\n</code></pre>",
    ]
    .join("\n");
    let out = transform_code_annotations(&raw);
    assert!(out.contains("<pre class=\"highlight\"><code>plain</code></pre>"));
    assert!(out.contains("<span class=\"mt-cl mt-cl-add\">한글 = 1</span>"));
    assert!(out.contains("<pre class=\"highlight mt-code-focus\"><code><span class=\"mt-cl mt-cl-focus\">keep = 1</span>\n<span class=\"mt-cl\"></span>\n</code></pre>"));
}
