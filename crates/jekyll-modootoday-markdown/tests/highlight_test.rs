use jekyll_modootoday_markdown::code::render_code_block;
use jekyll_modootoday_markdown::highlight::{highlight_code, MAX_HIGHLIGHT_BYTES};

#[test]
fn highlights_all_required_languages_with_rouge_classes_and_no_inline_styles() {
    let cases = [
        (
            "sh",
            "# comment\necho \"hello\" 42\nif true; then exit 0; fi",
            &[
                "class=\"c\"",
                "class=\"nb\"",
                "class=\"s\"",
                "class=\"mi\"",
                "class=\"k\"",
            ][..],
        ),
        (
            "bash",
            "curl https://example.com # fetch",
            &["class=\"nb\"", "class=\"c\""],
        ),
        (
            "zsh",
            "export PATH=\"/bin\"",
            &["class=\"k\"", "class=\"s\""],
        ),
        (
            "shell",
            "for f in a; do echo \"$f\"; done",
            &["class=\"k\"", "class=\"nb\""],
        ),
        (
            "console",
            "git status # check",
            &["class=\"nb\"", "class=\"c\""],
        ),
        (
            "ruby",
            "def greet(name)\n  puts \"hi\" # ok\nend",
            &[
                "class=\"k\"",
                "class=\"nf\"",
                "class=\"nb\"",
                "class=\"s\"",
                "class=\"c\"",
            ],
        ),
        ("rb", "class App; end", &["class=\"k\""]),
        (
            "js",
            "const fn = foo(1); // note",
            &["class=\"k\"", "class=\"nf\"", "class=\"mi\"", "class=\"c\""],
        ),
        (
            "javascript",
            "return JSON.parse(\"[]\");",
            &["class=\"k\"", "class=\"nb\"", "class=\"s\""],
        ),
        (
            "ts",
            "interface User { id: number }",
            &["class=\"k\"", "class=\"p\""],
        ),
        (
            "typescript",
            "export async function run() {}",
            &["class=\"k\"", "class=\"nf\""],
        ),
        (
            "json",
            "{\"name\": \"demo\", \"count\": 3, \"ok\": true}",
            &[
                "class=\"na\"",
                "class=\"s\"",
                "class=\"mi\"",
                "class=\"nb\"",
            ],
        ),
        (
            "yaml",
            "title: \"Docs\"\ncount: 2 # comment\nenabled: true",
            &[
                "class=\"na\"",
                "class=\"s\"",
                "class=\"mi\"",
                "class=\"c\"",
                "class=\"nb\"",
            ],
        ),
        ("yml", "sub-key: null", &["class=\"na\"", "class=\"nb\""]),
        (
            "rust",
            "pub fn main() { let x = Some(1); /* c */ }",
            &[
                "class=\"k\"",
                "class=\"nf\"",
                "class=\"nb\"",
                "class=\"mi\"",
                "class=\"c\"",
            ],
        ),
        ("rs", "let s = \"ok\";", &["class=\"k\"", "class=\"s\""]),
        (
            "python",
            "def add(a, b):\n    return len(\"x\") # py",
            &[
                "class=\"k\"",
                "class=\"nf\"",
                "class=\"nb\"",
                "class=\"s\"",
                "class=\"c\"",
            ],
        ),
        ("py", "x = True", &["class=\"nb\""]),
        (
            "html",
            "<!-- hi --><div class=\"box\">text</div>",
            &["class=\"c\"", "class=\"nt\"", "class=\"na\"", "class=\"s\""],
        ),
        (
            "xml",
            "<item id=\"1\"/>",
            &["class=\"nt\"", "class=\"na\"", "class=\"s\""],
        ),
        (
            "css",
            "/* c */ .a { color: red; margin: 4px; }",
            &["class=\"c\"", "class=\"na\"", "class=\"mi\"", "class=\"p\""],
        ),
        (
            "scss",
            "@include box; display: flex;",
            &["class=\"k\"", "class=\"na\"", "class=\"nb\""],
        ),
        (
            "go",
            "package main\nfunc main() { fmt.Println(\"hi\") }",
            &["class=\"k\"", "class=\"nf\"", "class=\"nb\"", "class=\"s\""],
        ),
        (
            "sql",
            "SELECT count(id) FROM docs WHERE id = 1 -- end",
            &["class=\"k\"", "class=\"nb\"", "class=\"mi\"", "class=\"c\""],
        ),
        (
            "diff",
            "@@ -1 +1 @@\n-old\n+new\n ctx",
            &["class=\"c\"", "class=\"gd\"", "class=\"gi\""],
        ),
    ];

    for (lang, src, expected) in cases {
        let html = render_code_block(lang, src);
        assert!(
            html.contains(&format!("class=\"language-{lang} highlighter-rouge\"")),
            "{lang} wrapper missing: {html}"
        );
        assert!(html.contains("<div class=\"highlight\"><pre class=\"highlight\"><code>"));
        assert!(
            !html.contains("style="),
            "{lang} emitted inline style: {html}"
        );
        for marker in expected {
            assert!(html.contains(marker), "{lang} missing {marker}: {html}");
        }
    }
}

#[test]
fn escapes_xss_payloads_and_falls_back_on_unknown_or_oversized_blocks() {
    let payload = "const x = \"<script>alert('1&2')</script>\"; // <b>&</b>";
    let js_html = highlight_code("js", payload);
    assert!(!js_html.contains("<script>"));
    assert!(!js_html.contains("<b>"));
    assert!(js_html.contains("&lt;script&gt;"));
    assert!(js_html.contains("&#39;1&amp;2&#39;"));

    let diff_html = highlight_code("diff", "-<img src=x onerror=1>\n+<script>x</script>");
    assert!(!diff_html.contains("<img"));
    assert!(!diff_html.contains("<script>"));
    assert!(diff_html.contains("&lt;img"));
    assert!(diff_html.contains("&lt;script&gt;"));

    let markup_html = highlight_code("html", "<a title=\"x&y\"><b>hi</b></a>");
    assert!(!markup_html.contains("<a "));
    assert!(markup_html.contains("&amp;y"));

    let unknown = highlight_code("brainfuck", "+++<b>");
    assert_eq!(unknown, "+++&lt;b&gt;");

    let huge = format!("{}<x>", "a".repeat(MAX_HIGHLIGHT_BYTES + 1));
    let fallback = highlight_code("rust", &huge);
    assert!(!fallback.contains("<span class="));
    assert!(fallback.ends_with("&lt;x&gt;"));
}
