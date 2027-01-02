use jekyll_modootoday_core::{escape_html, BuildConfig, HeroSpec};

use super::chrome::allowlisted_preset;
use super::feedback::{render_doc_feedback, url_encode};
use super::ThemePage;
use crate::standalone::pages::{canonical_link, core_css_links};

/// Builds head metadata tags plus optional layout stylesheets (`modootoday-docs-extra.css`, etc.).
pub(crate) fn render_head_meta_ext(
    p: &ThemePage<'_>,
    site_url: &str,
    b_raw: &str,
    b: &str,
    preset: &str,
    extra_css: &[&str],
) -> (String, String) {
    let (preset_attr, preset_css) = allowlisted_preset(preset).map_or_else(
        || (String::new(), String::new()),
        |n| {
            let link = format!(
                "<link rel=\"stylesheet\" href=\"{b}/assets/css/modootoday/presets/{n}.css\">"
            );
            (format!(" data-preset=\"{n}\""), link)
        },
    );
    let d = escape_html(p.description);
    let desc = if d.is_empty() {
        String::new()
    } else {
        format!("<meta name=\"description\" content=\"{d}\">")
    };
    let alt = p.twin_rel.map_or_else(String::new, |r| {
        format!(
            "<link rel=\"alternate\" type=\"text/markdown\" href=\"{b}/{}\">",
            escape_html(r.trim_start_matches('/'))
        )
    });
    let canon = canonical_link(site_url, b_raw, p.url);
    let css = core_css_links(b);
    let lay_css: String = extra_css
        .iter()
        .map(|s| format!("<link rel=\"stylesheet\" href=\"{b}/assets/css/{s}\">"))
        .collect();
    (
        preset_attr,
        format!("{desc}{canon}{alt}{css}{lay_css}{preset_css}"),
    )
}

/// Builds an absolute URL from `site_url`, normalized `baseurl`, and a path.
pub(crate) fn abs_url(site_url: &str, base: &str, path: &str) -> String {
    let sep = if path.starts_with('/') { "" } else { "/" };
    format!("{}{base}{sep}{path}", site_url.trim().trim_end_matches('/'))
}

/// Renders page actions (`open_in`) and zero-JS doc feedback bar for a theme-shell page.
pub(crate) fn render_page_extras(
    p: &ThemePage<'_>,
    cfg: Option<&BuildConfig>,
    b_raw: &str,
) -> (String, String) {
    let Some(c) = cfg else {
        return (String::new(), String::new());
    };
    let act = p.twin_rel.map_or_else(String::new, |r| {
        let tr = r.trim_start_matches('/');
        let tw_abs = abs_url(&c.site_url, b_raw, tr);
        render_open_in(&c.open_in, &format!("{b_raw}/{tr}"), &tw_abs)
    });
    let page_abs = abs_url(&c.site_url, b_raw, p.url);
    let fb = render_doc_feedback(c, p.doc_feedback, p.title, &page_abs);
    (act, fb)
}

/// Length-prefix hashes theme-shell parity config fields for cache invalidation.
pub(crate) fn push_theme_cfg_digest(buf: &mut Vec<u8>, cfg: &BuildConfig) {
    let ps = |b: &mut Vec<u8>, s: &str| {
        b.extend_from_slice(&(s.len() as u32).to_le_bytes());
        b.extend_from_slice(s.as_bytes());
    };
    let po = |b: &mut Vec<u8>, opt: Option<&str>| match opt {
        Some(s) => {
            b.push(1);
            ps(b, s);
        }
        None => b.push(0),
    };
    let pv = |b: &mut Vec<u8>, vals: &[String]| {
        b.extend_from_slice(&(vals.len() as u32).to_le_bytes());
        vals.iter().for_each(|v| ps(b, v));
    };
    buf.push(cfg.webmcp as u8);
    po(buf, cfg.doc_feedback_repo.as_deref());
    pv(buf, &cfg.doc_feedback_labels);
    po(buf, cfg.doc_feedback_url.as_deref());
    pv(buf, &cfg.open_in);
}

/// Renders the default `doc` layout body with optional global hero above the article.
pub(crate) fn render_default_body(
    p: &ThemePage<'_>,
    cfg: Option<&BuildConfig>,
    b_raw: &str,
    b: &str,
    crumb: &str,
    hero: Option<&HeroSpec>,
) -> String {
    let (act, fb) = render_page_extras(p, cfg, b_raw);
    let sb = super::chrome::render_sidebar(p.nav, p.url, b);
    let toc = super::chrome::render_toc(p.headings);
    let pg = super::chrome::render_pagination(p.nav, p.url, b);
    let hh = hero.map_or_else(String::new, |h| super::layouts::hero::render_hero(h, b_raw));
    format!(
        "<div class=\"mt-layout\">{sb}<main id=\"mt-content\" class=\"mt-doc-main mt-main\">\
         {crumb}{act}{hh}<article class=\"mt-doc mt-prose\">{}</article>{fb}{pg}</main>{toc}</div>",
        p.body_html
    )
}

/// Renders allowlisted `page_actions.open_in` links matching `_includes/modootoday/doc/page-actions.html`.
pub fn render_open_in(open_in: &[String], twin_href: &str, twin_abs_url: &str) -> String {
    if open_in.is_empty() || twin_abs_url.is_empty() {
        return String::new();
    }
    let prompt = url_encode(&format!("Read and summarize {twin_abs_url}"));
    let mut items = String::new();
    for raw in open_in {
        let (prefix, label) = match raw.trim().to_ascii_lowercase().as_str() {
            "claude" => ("https://claude.ai/new?q=", "Open in Claude"),
            "chatgpt" => ("https://chatgpt.com/?q=", "Open in ChatGPT"),
            "perplexity" => ("https://www.perplexity.ai/search?q=", "Open in Perplexity"),
            "gemini" => ("https://www.google.com/search?udm=50&q=", "Open in Gemini"),
            "grok" => ("https://grok.com/?q=", "Open in Grok"),
            _ => continue,
        };
        let href = escape_html(&format!("{prefix}{prompt}"));
        items.push_str(&format!(
            "<li><a href=\"{href}\" rel=\"noopener noreferrer\" target=\"_blank\">\
             <span data-nosnippet>{label}</span></a></li>"
        ));
    }
    if items.is_empty() {
        return String::new();
    }
    let tw = escape_html(twin_href);
    format!(
        "<details class=\"mt-menu mt-page-actions\" data-mt-twin=\"{tw}\">\
         <summary><span data-nosnippet>Page actions</span></summary><ul>{items}</ul></details>"
    )
}
