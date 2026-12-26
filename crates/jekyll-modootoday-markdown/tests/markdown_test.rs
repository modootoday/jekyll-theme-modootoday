use jekyll_modootoday_core::MarkdownItem;
use jekyll_modootoday_markdown::{alerts, render_batch, render_with_meta, slugify};

#[test]
fn slugify_handles_ascii_and_cjk_with_dedup() {
    assert_eq!(slugify("Hello World!"), "hello-world");
    assert_eq!(slugify("설치 안내"), "설치-안내");
    assert_eq!(slugify("日本語 ガイド"), "日本語-ガイド");
    let res = render_with_meta("p", "# Intro\n\n# Intro\n\n# Intro\n");
    let ids: Vec<&str> = res.headings.iter().map(|h| h.id.as_str()).collect();
    assert_eq!(ids, vec!["intro", "intro-1", "intro-2"]);
}

#[test]
fn renders_rouge_code_footnotes_math_tables_and_links() {
    let md = "\
# Guide

Read [setup](/setup/) and [ext](https://example.org) and [skip](javascript:alert(1)).

```rust
fn main() { println!(\"<ok>\"); }
```

Here is a note[^1].

$$E = mc^2$$

| A | B |
| - | - |
| 1 | 2 |

[^1]: Footnote body.
";
    let res = render_with_meta("guide", md);
    assert!(res
        .html
        .contains("class=\"language-rust highlighter-rouge\""));
    assert!(res.html.contains("&lt;ok&gt;"));
    assert!(res.html.contains(
        "<sup id=\"fnref:1\"><a href=\"#fn:1\" class=\"footnote\" rel=\"footnote\" role=\"doc-noteref\">1</a></sup>"
    ));
    assert!(res
        .html
        .contains("<div class=\"footnotes\" role=\"doc-endnotes\">"));
    assert!(res.html.contains("<li id=\"fn:1\">"));
    assert!(!res.html.contains("role=\"doc-endnote\""));
    assert!(res.html.contains(
        "class=\"reversefootnote\" role=\"doc-backlink\" aria-label=\"Back to content\""
    ));
    assert!(res.html.contains("$$E = mc^2$$"));
    assert!(res.html.contains("<table>"));
    assert_eq!(res.links, vec!["/setup/", "https://example.org"]);
}

#[test]
fn alerts_and_parallel_batch_preserve_order() {
    assert_eq!(alerts::alert_kind("[!NOTE]"), Some("NOTE"));
    assert_eq!(alerts::alert_kind("[!CAUTION]"), Some("CAUTION"));
    assert_eq!(alerts::alert_kind("[!UNKNOWN]"), None);
    let items = vec![
        MarkdownItem {
            id: "a".into(),
            source: "# Alpha".into(),
        },
        MarkdownItem {
            id: "b".into(),
            source: "# Beta".into(),
        },
    ];
    let out = render_batch(&items);
    assert_eq!(out.len(), 2);
    assert_eq!(out[0].id, "a");
    assert_eq!(out[1].id, "b");
    assert!(out[0].html.contains("id=\"alpha\""));
    assert!(out[1].html.contains("id=\"beta\""));
}
