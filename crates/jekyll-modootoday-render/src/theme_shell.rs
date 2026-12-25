use jekyll_modootoday_core::{escape_html, BuildConfig, Result, SafeRoot};
use rayon::prelude::*;

use crate::digest::{PageWork, PendingThemePage};
use crate::shell::norm_baseurl;
use crate::theme_chrome::{
    allowlisted_preset, render_breadcrumb, render_footer, render_pagination, render_sidebar,
    render_toc, NavEntry, SiteNav,
};

/// Context for rendering full strict-CSP theme chrome on a single page.
pub struct ThemePage<'a> {
    pub url: &'a str,
    pub title: &'a str,
    pub description: &'a str,
    pub lang: &'a str,
    pub body_html: &'a str,
    pub twin_rel: Option<&'a str>,
    pub headings: &'a [(u8, String, String)],
    pub nav: &'a SiteNav,
}

/// Emits a strict-CSP HTML5 document styled with the theme's full chrome hooks.
pub fn render_theme_shell(
    title: &str,
    description: &str,
    lang: &str,
    body_html: &str,
    twin_rel: Option<&str>,
    baseurl: &str,
    site_title: &str,
) -> String {
    let nav = SiteNav::default();
    let page = ThemePage {
        url: "/",
        title,
        description,
        lang,
        body_html,
        twin_rel,
        headings: &[],
        nav: &nav,
    };
    render_theme_shell_full(&page, baseurl, site_title, "")
}

/// Emits full strict-CSP theme chrome (sidebar, breadcrumb, TOC, pagination, footer, scripts).
pub fn render_theme_shell_full(
    p: &ThemePage<'_>,
    baseurl: &str,
    site_title: &str,
    preset: &str,
) -> String {
    let (t, d) = (escape_html(p.title), escape_html(p.description));
    let l = escape_html(if p.lang.is_empty() { "en" } else { p.lang });
    let b = escape_html(&norm_baseurl(baseurl));
    let brand = escape_html(if site_title.is_empty() {
        p.title
    } else {
        site_title
    });
    let (preset_attr, preset_css) = match allowlisted_preset(preset) {
        Some(n) => (
            format!(" data-preset=\"{n}\""),
            format!("<link rel=\"stylesheet\" href=\"{b}/assets/css/modootoday/presets/{n}.css\">"),
        ),
        None => (String::new(), String::new()),
    };
    let alt = p.twin_rel.map_or_else(String::new, |r| {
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
    let (sidebar, crumb) = (
        render_sidebar(p.nav, p.url, &b),
        render_breadcrumb(p.nav, p.url, p.title, &b),
    );
    let (toc, pager, footer) = (
        render_toc(p.headings),
        render_pagination(p.nav, p.url, &b),
        render_footer(&brand, &b),
    );
    let js = format!("{b}/assets/js/modootoday/chrome");
    format!(
        "<!doctype html><html lang=\"{l}\" data-theme=\"light\"{preset_attr}><head><meta charset=\"utf-8\">\
         <meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>{t}</title>{desc}{alt}\
         <link rel=\"stylesheet\" href=\"{b}/assets/css/modootoday.css\">\
         <link rel=\"stylesheet\" href=\"{b}/assets/css/modootoday/content/code.css\">{preset_css}\
         <script src=\"{js}/theme-init.js\"></script></head><body>\
         <header class=\"mt-header\"><a class=\"mt-brand\" href=\"{b}/\">{brand}</a>\
         <form class=\"mt-search\" action=\"{b}/search.html\" role=\"search\">\
         <input type=\"search\" name=\"q\" placeholder=\"Search\" aria-label=\"Search\"></form>\
         <button type=\"button\" class=\"mt-theme-toggle\" data-mt-theme-toggle aria-label=\"Toggle theme\">Theme</button></header>\
         <div class=\"mt-layout\">{sidebar}<main id=\"mt-content\" class=\"mt-doc-main\">{crumb}\
         <article class=\"mt-doc mt-prose\">{}</article>{pager}</main>{toc}</div>{footer}\
         <script src=\"{js}/theme-toggle.js\" defer></script>\
         <script src=\"{js}/search-keys.js\" defer></script></body></html>\n",
        p.body_html
    )
}

pub(crate) fn flush_theme_pages(
    dst: &SafeRoot,
    cfg: &BuildConfig,
    works: &[PageWork],
    pending: &[(usize, PendingThemePage)],
) -> Result<()> {
    if pending.is_empty() {
        return Ok(());
    }
    let nav = SiteNav::build(
        works
            .iter()
            .filter(|w| !w.fallback)
            .map(|w| NavEntry {
                url: w.url.clone(),
                title: w.title.clone(),
            })
            .collect(),
    );
    let base = norm_baseurl(&cfg.baseurl);
    pending.par_iter().try_for_each(|(idx, p)| {
        let w = &works[*idx];
        let page = ThemePage {
            url: &w.url,
            title: &w.title,
            description: &w.description,
            lang: &w.lang,
            body_html: &p.body_html,
            twin_rel: cfg.emit_twins.then_some(p.twin_rel.as_str()),
            headings: &p.headings,
            nav: &nav,
        };
        let html = render_theme_shell_full(&page, &base, &cfg.title, &cfg.preset);
        crate::emit::write_buffered(dst, &p.html_rel, html.as_bytes())
    })
}
