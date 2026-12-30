use jekyll_modootoday_core::{escape_html, BuildConfig, Result, SafeRoot};
use jekyll_modootoday_index::vectors::{emit_search_vectors_from_refs, VectorDocRef};

use crate::digest::PageWork;
use crate::emit::write_buffered;
use crate::shell::norm_baseurl;
use crate::standalone::sections::{
    render_from_front_matter, render_from_front_matter_with_ctx, SectionCtx,
};
use crate::theme::chrome::SiteNav;
use crate::theme::{render_theme_shell_full, ThemePage};

/// Returns `" dir=\"rtl\""` for RTL language bases (`ar`, `he`, `fa`, `ur`, `yi`, `ps`, `sd`, `ug`).
pub(crate) fn dir_attr(lang: &str) -> &'static str {
    let base = lang.trim().split('-').next().unwrap_or("");
    let rtl = ["ar", "he", "fa", "ur", "yi", "ps", "sd", "ug"];
    if rtl.iter().any(|&c| base.eq_ignore_ascii_case(c)) {
        " dir=\"rtl\""
    } else {
        ""
    }
}

/// Renders the core standalone stylesheet links for `theme_shell` pages.
pub(crate) fn core_css_links(b: &str) -> String {
    const SHEETS: [&str; 8] = [
        "modootoday.css",
        "modootoday/docs/doc.css",
        "modootoday/chrome/search.css",
        "modootoday/chrome/doc-nav.css",
        "modootoday/content/inline.css",
        "modootoday/content/code.css",
        "modootoday/chrome/footer.css",
        "modootoday/data/table.css",
    ];
    let mut out = String::with_capacity(SHEETS.len() * 72);
    for s in SHEETS {
        out.push_str(&format!(
            "<link rel=\"stylesheet\" href=\"{b}/assets/css/{s}\">"
        ));
    }
    out
}

/// Renders the accessible `<search class="mt-search">` header widget.
pub(crate) fn render_search_widget(b: &str, lang: &str) -> String {
    format!(
        "<search class=\"mt-search\" data-index=\"{b}/search.json\" data-lang=\"{lang}\">\
         <form class=\"mt-search-form\" action=\"{b}/search.html\">\
         <input type=\"search\" name=\"q\" placeholder=\"Search\" aria-label=\"Search\"></form>\
         <ul id=\"mt-search-results\" hidden></ul></search>"
    )
}

/// Renders canonical `<link rel="canonical">` when `site_url` is non-empty.
pub(crate) fn canonical_link(site_url: &str, base: &str, url: &str) -> String {
    let root = site_url.trim().trim_end_matches('/');
    if root.is_empty() {
        return String::new();
    }
    let sep = if url.starts_with('/') { "" } else { "/" };
    let abs = escape_html(&format!("{root}{base}{sep}{url}"));
    format!("<link rel=\"canonical\" href=\"{abs}\">")
}

/// Renders `<script type="module">` tags for standalone interactive chrome.
pub(crate) fn module_scripts(b: &str) -> String {
    let js = format!("{b}/assets/js/modootoday/chrome");
    format!(
        "<script type=\"module\" src=\"{js}/theme-toggle.js\"></script>\
         <script type=\"module\" src=\"{js}/search-keys.js\"></script>\
         <script type=\"module\" src=\"{b}/assets/js/modootoday/content/code-copy.js\"></script>"
    )
}

/// Renders native `c:` sections when front matter uses supported components.
pub fn render_page_sections(body_html: &str, yaml_header: &str) -> String {
    render_from_front_matter(body_html, yaml_header).unwrap_or_else(|| body_html.to_owned())
}

/// Renders native `c:` sections using site-level context.
pub fn render_page_sections_with_ctx(html: &str, yaml: &str, ctx: &SectionCtx) -> String {
    render_from_front_matter_with_ctx(html, yaml, ctx).unwrap_or_else(|| html.to_owned())
}

/// Emits standalone `search.html` and `404.html` when `theme_shell` is enabled.
pub(crate) fn write_standalone_pages(
    dst: &SafeRoot,
    cfg: &BuildConfig,
    works: &[PageWork],
) -> Result<()> {
    let base = norm_baseurl(&cfg.baseurl);
    let nav = SiteNav::default();
    let has = |p: &str| works.iter().any(|w| w.url == p);
    let write_stub = |rel: &str, url: &str, title: &str, desc: &str, body: &str| -> Result<()> {
        let p = ThemePage {
            url,
            title,
            description: desc,
            lang: &cfg.lang,
            body_html: body,
            twin_rel: None,
            headings: &[],
            nav: &nav,
            doc_feedback: false,
        };
        let html = render_theme_shell_full(&p, &base, &cfg.title, &cfg.preset);
        write_buffered(dst, rel, html.as_bytes())
    };
    if !has("/search/") && !has("/search.html") {
        let (b, l) = (escape_html(&base), escape_html(&cfg.lang));
        let body = format!(
            "<h1>Search</h1><search class=\"mt-search\" data-index=\"{b}/search.json\" data-lang=\"{l}\">\
             <form class=\"mt-search-form\" action=\"{b}/search.html\">\
             <input type=\"search\" name=\"q\" placeholder=\"Search documentation\" aria-label=\"Search\" autofocus></form>\
             <ul id=\"mt-search-results\" hidden></ul></search>"
        );
        let (u, t, d) = ("/search.html", "Search", "Search documentation");
        write_stub("search.html", u, t, d, &body)?;
    }
    if !has("/404/") && !has("/404.html") {
        let b = escape_html(&base);
        let body = format!(
            "<h1>Page not found</h1><p>The requested page could not be found.</p>\
             <p><a href=\"{b}/\">Return home</a></p>"
        );
        let (u, t, d) = ("/404.html", "Not Found", "Page not found");
        write_stub("404.html", u, t, d, &body)?;
    }
    Ok(())
}

pub(crate) fn write_vectors(dst: &SafeRoot, cfg: &BuildConfig, works: &[PageWork]) -> Result<()> {
    let refs: Vec<_> = works
        .iter()
        .filter(|w| w.search && !w.fallback && !w.title.is_empty())
        .map(|w| VectorDocRef {
            url: &w.url,
            title: &w.title,
            text: &w.search_text,
            headings: &w.headings,
            lang: &w.lang,
        })
        .collect();
    let out = emit_search_vectors_from_refs(&cfg.lang, &cfg.baseurl, &refs);
    out.files
        .iter()
        .try_for_each(|(n, body)| write_buffered(dst, n, body.as_bytes()))
}
