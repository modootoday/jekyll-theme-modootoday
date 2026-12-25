use jekyll_modootoday_core::escape_html;

use crate::shell::norm_baseurl;

/// Emits a strict-CSP HTML5 document styled with the theme's stylesheet and chrome hooks.
/// Contains zero inline `<script>` tags or `style=` attributes.
pub fn render_theme_shell(
    title: &str,
    description: &str,
    lang: &str,
    body_html: &str,
    twin_rel: Option<&str>,
    baseurl: &str,
    site_title: &str,
) -> String {
    let (t, d) = (escape_html(title), escape_html(description));
    let l = escape_html(if lang.is_empty() { "en" } else { lang });
    let b = escape_html(&norm_baseurl(baseurl));
    let brand = escape_html(if site_title.is_empty() {
        title
    } else {
        site_title
    });
    let alt = twin_rel.map_or_else(String::new, |r| {
        format!(
            "<link rel=\"alternate\" type=\"text/markdown\" href=\"{b}/{}\">",
            escape_html(r.trim_start_matches('/'))
        )
    });
    let desc = if d.is_empty() {
        String::new()
    } else {
        format!("<meta name=\"description\" content=\"{d}\">")
    };
    format!(
        "<!doctype html><html lang=\"{l}\" data-theme=\"light\"><head>\
         <meta charset=\"utf-8\">\
         <meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">\
         <title>{t}</title>{desc}{alt}\
         <link rel=\"stylesheet\" href=\"{b}/assets/css/modootoday.css\">\
         <link rel=\"stylesheet\" href=\"{b}/assets/css/modootoday/content/code.css\">\
         </head><body>\
         <header class=\"mt-header\">\
         <a class=\"mt-brand\" href=\"{b}/\">{brand}</a>\
         <form class=\"mt-search\" action=\"{b}/search.html\" role=\"search\">\
         <input type=\"search\" name=\"q\" placeholder=\"Search\" aria-label=\"Search\">\
         </form></header>\
         <main id=\"mt-content\" class=\"mt-doc-main\">\
         <article class=\"mt-doc mt-prose\">{body_html}</article>\
         </main></body></html>\n"
    )
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn render_configured_shell(
    cfg: &jekyll_modootoday_core::BuildConfig,
    title: &str,
    description: &str,
    lang: &str,
    body_html: &str,
    twin_rel: Option<&str>,
    baseurl: &str,
) -> String {
    if cfg.theme_shell {
        render_theme_shell(
            title,
            description,
            lang,
            body_html,
            twin_rel,
            baseurl,
            &cfg.title,
        )
    } else {
        crate::shell::render_html_shell_with_baseurl(
            title,
            description,
            lang,
            body_html,
            twin_rel,
            baseurl,
        )
    }
}
