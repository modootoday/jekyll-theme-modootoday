pub mod actions;
pub mod chrome;
pub mod feedback;
mod nav;

use jekyll_modootoday_core::{escape_html, BuildConfig};

use self::actions::{render_head_meta, render_page_extras};
use self::chrome::{
    render_breadcrumb, render_footer, render_pagination, render_sidebar, render_toc, SiteNav,
};
use crate::shell::norm_baseurl;
use crate::standalone::pages::{dir_attr, module_scripts, render_search_widget};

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
    pub doc_feedback: bool,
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
        doc_feedback: false,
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
    render_shell_inner(p, "", baseurl, site_title, preset, None)
}

/// Emits full strict-CSP theme chrome including `<link rel="canonical">` when `site_url` is set.
pub fn render_theme_shell_with_url(
    p: &ThemePage<'_>,
    site_url: &str,
    baseurl: &str,
    site_title: &str,
    preset: &str,
) -> String {
    render_shell_inner(p, site_url, baseurl, site_title, preset, None)
}

/// Emits full strict-CSP theme chrome including `doc_feedback` and `page_actions.open_in` parity.
pub fn render_theme_shell_with_cfg(p: &ThemePage<'_>, cfg: &BuildConfig, baseurl: &str) -> String {
    render_shell_inner(
        p,
        &cfg.site_url,
        baseurl,
        &cfg.title,
        &cfg.preset,
        Some(cfg),
    )
}

fn render_shell_inner(
    p: &ThemePage<'_>,
    site_url: &str,
    baseurl: &str,
    site_title: &str,
    preset: &str,
    cfg: Option<&BuildConfig>,
) -> String {
    let t = escape_html(p.title);
    let l = escape_html(if p.lang.is_empty() { "en" } else { p.lang });
    let dir = dir_attr(&l);
    let b_raw = norm_baseurl(baseurl);
    let b = escape_html(&b_raw);
    let brand = escape_html(if site_title.is_empty() {
        p.title
    } else {
        site_title
    });
    let (preset_attr, head_meta) = render_head_meta(p, site_url, &b_raw, &b, preset);
    let search = render_search_widget(&b, &l);
    let sidebar = render_sidebar(p.nav, p.url, &b);
    let crumb = render_breadcrumb(p.nav, p.url, p.title, &b);
    let (actions, feedback) = render_page_extras(p, cfg, &b_raw);
    let toc = render_toc(p.headings);
    let pager = render_pagination(p.nav, p.url, &b);
    let footer = render_footer(&brand, &b);
    let init_js = format!("{b}/assets/js/modootoday/chrome/theme-init.js");
    let mods = module_scripts(&b);
    format!(
        "<!doctype html><html lang=\"{l}\"{dir}{preset_attr}><head><meta charset=\"utf-8\">\
         <meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>{t}</title>\
         {head_meta}<script src=\"{init_js}\"></script></head><body>\
         <header class=\"mt-header\"><a class=\"mt-brand\" href=\"{b}/\">{brand}</a>{search}\
         <button type=\"button\" class=\"mt-theme-toggle\" data-mt-theme-toggle aria-pressed=\"false\" aria-label=\"Toggle theme\">Theme</button></header>\
         <div class=\"mt-layout\">{sidebar}<main id=\"mt-content\" class=\"mt-doc-main mt-main\">{crumb}{actions}\
         <article class=\"mt-doc mt-prose\">{}</article>{feedback}{pager}</main>{toc}</div>{footer}{mods}</body></html>\n",
        p.body_html
    )
}

pub(crate) use crate::standalone::flush::flush_theme_pages;
