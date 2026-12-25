use jekyll_modootoday_core::escape_html;

/// Wraps a fenced code block in Kramdown/Rouge-compatible HTML markup without
/// requiring a heavyweight syntax highlighter in Wave 1.
pub fn render_code_block(info: &str, body: &str) -> String {
    let lang = info
        .split_whitespace()
        .next()
        .unwrap_or("")
        .trim()
        .to_ascii_lowercase();
    let lang_class = if lang.is_empty() {
        "language-plaintext".to_owned()
    } else {
        format!("language-{}", sanitize_class(&lang))
    };
    let escaped = escape_html(body);
    format!(
        "<div class=\"{lang_class} highlighter-rouge\"><div class=\"highlight\">\
         <pre class=\"highlight\"><code>{escaped}</code></pre></div></div>\n"
    )
}

fn sanitize_class(raw: &str) -> String {
    let mut out = String::with_capacity(raw.len());
    for ch in raw.chars() {
        if ch.is_ascii_alphanumeric() || ch == '-' || ch == '_' || ch == '+' {
            out.push(ch);
        }
    }
    if out.is_empty() {
        "plaintext".to_owned()
    } else {
        out
    }
}
