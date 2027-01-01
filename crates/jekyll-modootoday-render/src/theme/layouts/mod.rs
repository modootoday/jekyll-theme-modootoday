pub mod blog;
pub mod docs_extra;
pub mod home;
pub mod hub;
pub mod listing;
pub mod news;
pub mod parse;
pub mod post;

use jekyll_modootoday_core::{escape_html, PageLayoutMeta, PostSummary};

use self::hub::safe_link;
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

/// Returns the optional layout-specific stylesheet relative path (under `/assets/css/`).
pub fn extra_css_for_layout(layout: &str) -> Option<&'static str> {
    match layout.trim() {
        "hub" | "changelog" | "roadmap" => Some("modootoday-docs-extra.css"),
        "blog" | "news" | "archive" => Some("modootoday-blog.css"),
        "directory" => Some("modootoday-directory.css"),
        _ => None,
    }
}

/// Returns the `<main>` CSS classes for the given layout name.
pub fn main_classes(layout: &str) -> &'static str {
    match layout.trim() {
        "home" => "mt-shell-wide mt-home",
        "hub" => "mt-dx mt-dx-hub",
        "changelog" => "mt-dx mt-dx-changelog",
        "roadmap" => "mt-dx mt-dx-roadmap",
        "directory" => "mt-shell-wide mt-dir-page",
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

/// Renders a single post card matching `_includes/modootoday/blog/card.html` hooks.
pub(crate) fn render_card(
    p: &PostSummary,
    base: &str,
    heading: &str,
    featured: bool,
    show_excerpt: bool,
) -> String {
    let cls = if featured {
        "mt-post-card mt-post-featured"
    } else {
        "mt-post-card"
    };
    let h = if heading == "h2" { "h2" } else { "h3" };
    let link = safe_link(&p.title, &p.url, false, base);
    let date = if p.date.is_empty() {
        String::new()
    } else {
        let d = escape_html(&p.date);
        format!("<time class=\"mt-post-date\" datetime=\"{d}\">{d}</time>")
    };
    let ex = if show_excerpt && !p.excerpt.is_empty() {
        format!(
            "<p class=\"mt-post-excerpt\">{}</p>",
            escape_html(&p.excerpt)
        )
    } else {
        String::new()
    };
    format!(
        "<article class=\"{cls}\"><{h} class=\"mt-post-title\">{link}</{h}>{date}{ex}</article>"
    )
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
        "directory" => listing::render_directory(page, meta, base),
        "archive" => listing::render_archive(page, meta, posts, base, crumb),
        "changelog" => docs_extra::render_changelog(page, meta, base),
        "roadmap" => docs_extra::render_roadmap(page, meta, base),
        _ => return None,
    };
    let cls = main_classes(&meta.layout);
    Some(format!(
        "<div class=\"mt-layout\"><main id=\"mt-content\" class=\"{cls}\">{inner}</main></div>"
    ))
}
