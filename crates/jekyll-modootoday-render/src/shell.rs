use jekyll_modootoday_core::escape_html;

/// Converts a source relative Markdown path and optional front matter permalink into a site URL.
pub fn rel_to_url(rel_path: &str, permalink: &str) -> String {
    let p = permalink.trim();
    if !p.is_empty() && p.starts_with('/') {
        return p.to_owned();
    }
    let stem = rel_path
        .strip_suffix(".markdown")
        .or_else(|| rel_path.strip_suffix(".md"))
        .unwrap_or(rel_path);
    if stem == "index" {
        "/".to_owned()
    } else if let Some(dir) = stem.strip_suffix("/index") {
        format!("/{dir}/")
    } else {
        format!("/{stem}/")
    }
}

/// Maps a site URL to `(html_rel_path, twin_md_rel_path)` under destination.
pub fn url_to_out_paths(url: &str) -> (String, String) {
    let clean = url.trim_start_matches('/');
    if clean.is_empty() {
        ("index.html".to_owned(), "index.md".to_owned())
    } else if clean.ends_with(".html") {
        let md = format!("{}.md", clean.trim_end_matches(".html"));
        (clean.to_owned(), md)
    } else {
        let dir = clean.trim_end_matches('/');
        (format!("{dir}/index.html"), format!("{dir}/index.md"))
    }
}

/// Emits a clean, CSP-safe `md-components v1`-compatible HTML shell for streaming builds.
pub fn render_html_shell(
    title: &str,
    description: &str,
    lang: &str,
    body_html: &str,
    twin_rel: Option<&str>,
) -> String {
    let t = escape_html(title);
    let d = escape_html(description);
    let l = escape_html(if lang.is_empty() { "en" } else { lang });
    let alt_link = match twin_rel {
        Some(rel) => format!(
            "<link rel=\"alternate\" type=\"text/markdown\" href=\"/{}\">",
            escape_html(rel.trim_start_matches('/'))
        ),
        None => String::new(),
    };
    let meta_desc = if d.is_empty() {
        String::new()
    } else {
        format!("<meta name=\"description\" content=\"{d}\">")
    };
    format!(
        "<!doctype html><html lang=\"{l}\"><head><meta charset=\"utf-8\">\
         <meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">\
         <title>{t}</title>{meta_desc}{alt_link}</head>\
         <body><main class=\"mt-prose\">{body_html}</main></body></html>\n"
    )
}
