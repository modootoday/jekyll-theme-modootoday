use std::fs;
use std::path::PathBuf;

use jekyll_modootoday_transform::code_annotations::transform_code_dx;
use serde::Deserialize;

#[derive(Deserialize)]
struct Case {
    id: String,
    code_annotations: bool,
    code_line_numbers: bool,
    input: String,
    expected: String,
}

#[test]
fn shared_ssot_parity_corpus_matches_exactly() {
    let path =
        PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../test/fixtures/code-dx/cases.json");
    let raw = fs::read_to_string(&path).expect("read cases.json");
    let cases: Vec<Case> = serde_json::from_str(&raw).expect("parse cases.json");
    assert!(cases.len() >= 15, "expected rich shared corpus");
    for c in cases {
        let got = transform_code_dx(&c.input, c.code_annotations, c.code_line_numbers);
        assert_eq!(got, c.expected, "case '{}' mismatch", c.id);
    }
}

#[test]
fn collapse_nesting_depth_is_bounded() {
    let mut lines = vec!["<pre class=\"highlight\"><code>".to_owned()];
    for i in 0..10 {
        lines.push(format!("// [!code collapse:L{i}]"));
    }
    lines.push("body".to_owned());
    for _ in 0..10 {
        lines.push("// [!code collapse:end]".to_owned());
    }
    lines.push("</code></pre>".to_owned());
    let html = lines.join("\n");
    let out = transform_code_dx(&html, true, false);
    assert_eq!(
        out.matches("<details class=\"mt-code-collapse\">").count(),
        8
    );
    assert_eq!(out.matches("</details>").count(), 8);
}
