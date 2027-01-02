pub mod actions;
pub mod chrome;
pub mod feedback;
pub mod layouts;
mod nav;

use jekyll_modootoday_core::{escape_html, BuildConfig, PageLayoutMeta, PostSummary};

use self::actions::{render_default_body, render_head_meta_ext};
use self::chrome::{render_breadcrumb, render_footer, SiteNav};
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
    let p = ThemePage {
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
    render_shell(&p, "", baseurl, site_title, "", None, None, &[])
}

pub fn render_theme_shell_full(p: &ThemePage<'_>, base: &str, title: &str, preset: &str) -> String {
    render_shell(p, "", base, title, preset, None, None, &[])
}

pub fn render_theme_shell_with_url(
    p: &ThemePage<'_>,
    site_url: &str,
    base: &str,
    title: &str,
    preset: &str,
) -> String {
    render_shell(p, site_url, base, title, preset, None, None, &[])
}

pub fn render_theme_shell_with_cfg(p: &ThemePage<'_>, cfg: &BuildConfig, base: &str) -> String {
    render_shell(
        p,
        &cfg.site_url,
        base,
        &cfg.title,
        &cfg.preset,
        Some(cfg),
        None,
        &[],
    )
}

pub fn render_layout_page(
    p: &ThemePage<'_>,
    meta: &PageLayoutMeta,
    posts: &[PostSummary],
    cfg: &BuildConfig,
    base: &str,
) -> String {
    render_shell(
        p,
        &cfg.site_url,
        base,
        &cfg.title,
        &cfg.preset,
        Some(cfg),
        Some(meta),
        posts,
    )
}

#[allow(clippy::too_many_arguments)]
fn render_shell(
    p: &ThemePage<'_>,
    site_url: &str,
    baseurl: &str,
    site_title: &str,
    preset: &str,
    cfg: Option<&BuildConfig>,
    lm: Option<&PageLayoutMeta>,
    posts: &[PostSummary],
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
    let extra = lm.map_or(&[][..], |m| layouts::extra_css_for_layout(&m.layout));
    let (pa, head) = render_head_meta_ext(p, site_url, &b_raw, &b, preset, extra);
    let crumb = render_breadcrumb(p.nav, p.url, p.title, &b);
    let body = lm
        .and_then(|m| layouts::dispatch_layout(p, m, posts, &b_raw, &crumb))
        .unwrap_or_else(|| {
            let hero = lm.and_then(|m| m.hero.as_ref());
            render_default_body(p, cfg, &b_raw, &b, &crumb, hero)
        });
    format!(
        "<!doctype html><html lang=\"{l}\"{dir}{pa}><head><meta charset=\"utf-8\">\
         <meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>{t}</title>\
         {head}<script src=\"{b}/assets/js/modootoday/chrome/theme-init.js\"></script></head><body>\
         <header class=\"mt-header\"><a class=\"mt-brand\" href=\"{b}/\">{brand}</a>{}\
         <button type=\"button\" class=\"mt-theme-toggle\" data-mt-theme-toggle aria-pressed=\"false\" aria-label=\"Toggle theme\">Theme</button></header>\
         {body}{}{}</body></html>\n",
        render_search_widget(&b, &l),
        render_footer(&brand, &b),
        module_scripts(&b)
    )
}

pub(crate) use crate::standalone::flush::flush_theme_pages;
