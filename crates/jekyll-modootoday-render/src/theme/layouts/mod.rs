pub mod blog;
pub mod detail;
pub mod docs_extra;
pub mod hero;
pub mod home;
pub mod hub;
pub mod listing;
pub mod marketing;
pub mod news;
pub mod parse;
pub mod post;

use jekyll_modootoday_core::{escape_html, PageLayoutMeta, PostSummary};

pub(crate) use self::blog::render_card;
use self::hub::is_dir_layout;
use super::ThemePage;

/// Validates a URL against unsafe schemes (`javascript:`, `data:`, `vbscript:`) and control chars.
pub fn safe_href(raw: &str, base: &str) -> Option<String> {
    let s = raw.trim();
    if s.is_empty() || s.starts_with("//") || s.chars().any(|c| c.is_control() || c == '\\') {
        return None;
    }
    let lower = s.to_ascii_lowercase();
    if lower.starts_with("http://") || lower.starts_with("https://") {
        let auth = s
            .split_once("://")
            .map_or("", |(_, r)| r)
            .split(['/', '?', '#'])
            .next()
            .unwrap_or("");
        return (!auth.is_empty() && !auth.contains('@')).then(|| escape_html(s));
    }
    if lower.starts_with("mailto:") || s.starts_with('#') || s.starts_with('?') {
        return Some(escape_html(s));
    }
    if let Some(colon) = s.find(':') {
        if !s[..colon].contains(['/', '?', '#']) {
            return None;
        }
    }
    let sep = if s.starts_with('/') { "" } else { "/" };
    Some(escape_html(&format!("{base}{sep}{s}")))
}

/// Validates media/form resource URLs: `http://`, `https://`, or relative only (no `mailto:`, `#`, `?`).
pub(crate) fn safe_resource_href(raw: &str, base: &str) -> Option<String> {
    let s = raw.trim();
    if s.is_empty() || s.starts_with(['#', '?']) || s.to_ascii_lowercase().starts_with("mailto:") {
        return None;
    }
    safe_href(s, base)
}

/// Returns optional layout-specific stylesheet relative paths (under `/assets/css/`).
pub fn extra_css_for_layout(layout: &str) -> &'static [&'static str] {
    match layout.trim() {
        "hub" | "changelog" | "roadmap" => &["modootoday-docs-extra.css"],
        "blog" | "news" | "archive" => &["modootoday-blog.css"],
        l if is_dir_layout(l) => &["modootoday-directory.css"],
        "pricing" => &[
            "modootoday-marketing.css",
            "modootoday/showcase/pricing.css",
        ],
        l if marketing::is_marketing_layout(l) => &["modootoday-marketing.css"],
        l if detail::is_detail_layout(l) => &["modootoday-detail.css"],
        _ => &[],
    }
}

/// Returns the `<main>` CSS classes for the given layout name.
pub fn main_classes(layout: &str) -> &'static str {
    match layout.trim() {
        "home" => "mt-shell-wide mt-home",
        "hub" => "mt-dx mt-dx-hub",
        "changelog" => "mt-dx mt-dx-changelog",
        "roadmap" => "mt-dx mt-dx-roadmap",
        l if is_dir_layout(l) => "mt-shell-wide mt-dir-page",
        "brand" => "mt-mk mt-mk-brand",
        "contact" => "mt-mk mt-mk-contact",
        "download" => "mt-mk mt-mk-download",
        "feature" => "mt-mk mt-mk-feature",
        "links" => "mt-mk mt-mk-links",
        "pricing" => "mt-mk mt-mk-pricing",
        _ => "mt-doc-main mt-main",
    }
}

/// Returns an ASCII slug matching Liquid's basic `slugify` filter.
pub(crate) fn slugify(text: &str) -> String {
    let (mut out, mut dash) = (String::new(), true);
    for ch in text.chars() {
        if ch.is_ascii_alphanumeric() {
            out.push(ch.to_ascii_lowercase());
            dash = false;
        } else if !dash {
            out.push('-');
            dash = true;
        }
    }
    out.trim_end_matches('-').to_owned()
}

/// Normalizes blog variant to `"list"`, `"grid"`, or `"magazine"`.
pub(crate) fn norm_variant(v: &str) -> &'static str {
    match v.trim() {
        "grid" => "grid",
        "magazine" => "magazine",
        _ => "list",
    }
}

/// Dispatches inner `<main>` HTML for standalone theme-shell parity layouts.
pub fn dispatch_layout(
    page: &ThemePage<'_>,
    meta: &PageLayoutMeta,
    posts: &[PostSummary],
    base: &str,
    crumb: &str,
) -> Option<String> {
    let inner = match meta.layout.trim() {
        "home" => home::render(page, meta, posts, base),
        "hub" => hub::render(page, meta, base),
        "blog" => blog::render(page, meta, posts, base, crumb),
        "news" => news::render(page, meta, posts, base),
        "directory" | "events" | "integrations" | "jobs" | "portfolio" | "sponsors" | "team" => {
            listing::render_directory(page, meta, base)
        }
        "archive" => listing::render_archive(page, meta, posts, base, crumb),
        "changelog" => docs_extra::render_changelog(page, meta, base),
        "roadmap" => docs_extra::render_roadmap(page, meta, base),
        l if marketing::is_marketing_layout(l) => marketing::render(page, meta, base),
        l if detail::is_detail_layout(l) => detail::render(page, meta, base),
        _ => return None,
    };
    let hh = if meta.layout.trim() == "home" {
        String::new()
    } else {
        meta.hero
            .as_ref()
            .map_or_else(String::new, |h| hero::render_hero(h, base))
    };
    let cls = main_classes(&meta.layout);
    Some(format!(
        "<div class=\"mt-layout\"><main id=\"mt-content\" class=\"{cls}\">{hh}{inner}</main></div>"
    ))
}
