pub mod blog;
pub mod home;
pub mod hub;
pub mod news;
pub mod parse;
pub mod post;

use jekyll_modootoday_core::{escape_html, PageLayoutMeta, PostSummary};

use super::ThemePage;

/// Validates a URL against unsafe schemes (`javascript:`, `data:`, `vbscript:`) and control chars.
pub fn safe_href(raw: &str, base: &str) -> Option<String> {
    let s = raw.trim();
    if s.is_empty() || s.chars().any(|c| c.is_control() || c == '\\') {
        return None;
    }
    if s.starts_with("//") {
        return None;
    }
    let lower = s.to_ascii_lowercase();
    if lower.starts_with("http://") || lower.starts_with("https://") {
        let after = s.split_once("://").map_or("", |(_, r)| r);
        let auth = after.split(['/', '?', '#']).next().unwrap_or("");
        return (!auth.is_empty() && !auth.contains('@')).then(|| escape_html(s));
    }
    if lower.starts_with("mailto:") {
        return Some(escape_html(s));
    }
    if let Some(colon) = s.find(':') {
        let before = &s[..colon];
        if !before.contains('/') && !before.contains('?') && !before.contains('#') {
            return None;
        }
    }
    if s.starts_with('#') || s.starts_with('?') {
        return Some(escape_html(s));
    }
    if s.starts_with('/') {
        return Some(escape_html(&format!("{base}{s}")));
    }
    Some(escape_html(&format!("{base}/{s}")))
}

/// Returns the optional layout-specific stylesheet relative path (under `/assets/css/`).
pub fn extra_css_for_layout(layout: &str) -> Option<&'static str> {
    match layout.trim() {
        "hub" => Some("modootoday-docs-extra.css"),
        "blog" | "news" => Some("modootoday-blog.css"),
        _ => None,
    }
}

/// Returns the `<main>` CSS classes for the given layout name.
pub fn main_classes(layout: &str) -> &'static str {
    match layout.trim() {
        "home" => "mt-shell-wide mt-home",
        "hub" => "mt-dx mt-dx-hub",
        "blog" | "news" => "mt-doc-main mt-main",
        _ => "mt-doc-main mt-main",
    }
}

/// Returns an ASCII slug matching Liquid's basic `slugify` filter.
pub(crate) fn slugify(text: &str) -> String {
    let mut out = String::new();
    let mut prev_dash = true;
    for ch in text.chars() {
        if ch.is_ascii_alphanumeric() {
            out.push(ch.to_ascii_lowercase());
            prev_dash = false;
        } else if !prev_dash {
            out.push('-');
            prev_dash = true;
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
    let h = match heading {
        "h2" => "h2",
        _ => "h3",
    };
    let title = escape_html(&p.title);
    let link = match safe_href(&p.url, base) {
        Some(u) => format!("<a href=\"{u}\">{title}</a>"),
        None => title,
    };
    let date = if p.date.is_empty() {
        String::new()
    } else {
        let d = escape_html(&p.date);
        format!("<time class=\"mt-post-date\" datetime=\"{d}\">{d}</time>")
    };
    let excerpt = if show_excerpt && !p.excerpt.is_empty() {
        format!(
            "<p class=\"mt-post-excerpt\">{}</p>",
            escape_html(&p.excerpt)
        )
    } else {
        String::new()
    };
    format!("<article class=\"{cls}\"><{h} class=\"mt-post-title\">{link}</{h}>{date}{excerpt}</article>")
}

/// Dispatches inner `<main>` HTML for `home`, `hub`, `blog`, or `news` layouts.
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
        _ => return None,
    };
    let cls = main_classes(&meta.layout);
    Some(format!(
        "<div class=\"mt-layout\"><main id=\"mt-content\" class=\"{cls}\">{inner}</main></div>"
    ))
}
