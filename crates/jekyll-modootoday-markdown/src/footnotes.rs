use jekyll_modootoday_core::escape_html;

/// Renders Kramdown-compatible footnote reference markup.
pub fn render_fn_ref(label: &str, num: usize) -> String {
    let id = sanitize_fn_id(label);
    format!(
        "<sup id=\"fnref:{id}\" role=\"doc-noteref\">\
         <a href=\"#fn:{id}\" class=\"footnote\" rel=\"footnote\">{num}</a></sup>"
    )
}

/// Renders Kramdown-compatible endnotes container (`div.footnotes[role="doc-endnotes"]`).
pub fn render_footnotes_block(defs: &[(String, String)]) -> String {
    if defs.is_empty() {
        return String::new();
    }
    let mut out = String::from("<div class=\"footnotes\" role=\"doc-endnotes\">\n<ol>\n");
    for (label, html) in defs {
        let id = sanitize_fn_id(label);
        let body = html.trim();
        let back = format!(
            "&#160;<a href=\"#fnref:{id}\" class=\"reversefootnote\" role=\"doc-backlink\">&#8617;</a>"
        );
        if let Some(prefix) = body.strip_suffix("</p>") {
            out.push_str(&format!(
                "<li id=\"fn:{id}\" role=\"doc-endnote\">{prefix}{back}</p></li>\n"
            ));
        } else {
            out.push_str(&format!(
                "<li id=\"fn:{id}\" role=\"doc-endnote\"><p>{body}{back}</p></li>\n"
            ));
        }
    }
    out.push_str("</ol>\n</div>\n");
    out
}

fn sanitize_fn_id(raw: &str) -> String {
    let mut out = String::with_capacity(raw.len());
    for ch in raw.chars() {
        if ch.is_ascii_alphanumeric() || ch == '-' || ch == '_' || ch == ':' || ch == '.' {
            out.push(ch);
        }
    }
    if out.is_empty() {
        "1".to_owned()
    } else {
        escape_html(&out)
    }
}
