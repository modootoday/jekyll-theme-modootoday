use jekyll_modootoday_markdown::code::render_code_block;
use jekyll_modootoday_markdown::highlight::highlight_code;

#[test]
fn highlights_all_extra_languages_with_rouge_classes_and_xss_safety() {
    let cases = [
        (
            "c",
            "int main() { return printf(\"hi\"); } // c",
            &[
                "class=\"k\"",
                "class=\"nf\"",
                "class=\"nb\"",
                "class=\"s\"",
                "class=\"c\"",
            ][..],
        ),
        ("h", "extern const char *name;", &["class=\"k\""]),
        (
            "cpp",
            "namespace n { std::vector<int> v; /* x */ }",
            &["class=\"k\"", "class=\"nb\"", "class=\"c\""],
        ),
        ("cc", "auto x = nullptr;", &["class=\"k\"", "class=\"nb\""]),
        (
            "cxx",
            "constexpr int k = 1;",
            &["class=\"k\"", "class=\"mi\""],
        ),
        ("hpp", "class Box {};", &["class=\"k\""]),
        (
            "java",
            "public class App { String s = \"ok\"; }",
            &["class=\"k\"", "class=\"nb\"", "class=\"s\""],
        ),
        (
            "kotlin",
            "fun greet() { println(\"hi\") }",
            &["class=\"k\"", "class=\"nf\"", "class=\"nb\"", "class=\"s\""],
        ),
        (
            "kt",
            "val n: Int = 1",
            &["class=\"k\"", "class=\"nb\"", "class=\"mi\""],
        ),
        (
            "swift",
            "func run() -> Bool { return true }",
            &["class=\"k\"", "class=\"nb\""],
        ),
        (
            "csharp",
            "public class C { var x = null; }",
            &["class=\"k\"", "class=\"nb\""],
        ),
        (
            "cs",
            "async Task Run() {}",
            &["class=\"k\"", "class=\"nb\""],
        ),
        (
            "php",
            "function f() { return json_encode(\"a\"); } # c",
            &[
                "class=\"k\"",
                "class=\"nf\"",
                "class=\"nb\"",
                "class=\"s\"",
                "class=\"c\"",
            ],
        ),
        (
            "toml",
            "title = \"Docs\"\nenabled = true # ok",
            &["class=\"na\"", "class=\"s\"", "class=\"nb\"", "class=\"c\""],
        ),
        (
            "graphql",
            "query GetDoc { doc(id: \"1\") } # gql",
            &["class=\"k\"", "class=\"nf\"", "class=\"s\"", "class=\"c\""],
        ),
        (
            "gql",
            "type Page { id: ID }",
            &["class=\"k\"", "class=\"nb\""],
        ),
        (
            "dockerfile",
            "FROM alpine:3.20 AS base\nRUN echo \"ok\"",
            &["class=\"k\"", "class=\"nb\"", "class=\"s\""],
        ),
        ("docker", "WORKDIR /app", &["class=\"k\""]),
        (
            "hcl",
            "resource \"null_resource\" \"a\" { count = 1 }",
            &["class=\"k\"", "class=\"s\"", "class=\"mi\""],
        ),
        (
            "terraform",
            "variable \"env\" { type = string }",
            &["class=\"k\"", "class=\"s\"", "class=\"nb\""],
        ),
        (
            "tf",
            "output \"id\" { value = true }",
            &["class=\"k\"", "class=\"nb\""],
        ),
        (
            "liquid",
            "{% if site.ok %}{{ \"hi\" }}{% endif %}",
            &["class=\"k\"", "class=\"nb\"", "class=\"s\""],
        ),
        (
            "ini",
            "host = \"127.0.0.1\" ; comment\nflag = yes",
            &["class=\"na\"", "class=\"s\"", "class=\"c\"", "class=\"nb\""],
        ),
        (
            "cfg",
            "debug = false # note",
            &["class=\"na\"", "class=\"nb\"", "class=\"c\""],
        ),
    ];
    for (lang, src, expected) in cases {
        let html = render_code_block(lang, src);
        assert!(
            html.contains(&format!("class=\"language-{lang} highlighter-rouge\"")),
            "{lang}: {html}"
        );
        assert!(!html.contains("style="), "{lang} inline style: {html}");
        for marker in expected {
            assert!(html.contains(marker), "{lang} missing {marker}: {html}");
        }
    }
    let xss = highlight_code("liquid", "{% assign x = \"<script>1&2</script>\" %}");
    assert!(!xss.contains("<script>") && xss.contains("&lt;script&gt;"));
}
