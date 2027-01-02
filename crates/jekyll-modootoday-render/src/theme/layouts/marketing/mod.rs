pub mod pages;
pub mod pages_extra;
pub mod parse;
pub mod parse_items;
pub mod parse_plan;
pub mod pricing;

use jekyll_modootoday_core::{escape_html, PageLayoutMeta};

use super::super::ThemePage;
use super::safe_href;

pub(crate) fn is_marketing_layout(layout: &str) -> bool {
    matches!(
        layout.trim(),
        "brand" | "contact" | "download" | "feature" | "links" | "pricing"
    )
}

pub(crate) fn link_attrs(new_window: bool) -> &'static str {
    if new_window {
        " target=\"_blank\" rel=\"noopener noreferrer\""
    } else {
        ""
    }
}

/// Renders `_includes/modootoday/marketing/head.html` parity markup.
pub(crate) fn render_head(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let lead = if page.description.trim().is_empty() {
        String::new()
    } else {
        format!(
            "<p class=\"mt-mk-lead\">{}</p>",
            escape_html(page.description)
        )
    };
    let mut btns = String::new();
    for a in &meta.marketing.actions {
        if let Some(href) = safe_href(&a.url, base) {
            btns.push_str(&format!(
                "<a class=\"mt-mk-btn\" href=\"{href}\">{}</a>",
                escape_html(&a.label)
            ));
        }
    }
    let acts = if btns.is_empty() {
        String::new()
    } else {
        format!("<p class=\"mt-mk-actions\">{btns}</p>")
    };
    format!(
        "<header class=\"mt-mk-head\"><h1 id=\"mt-mk-title\">{}</h1>{lead}{acts}</header>",
        escape_html(page.title)
    )
}

/// Dispatches inner `<main>` HTML for the 6 marketing layouts.
pub fn render(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    match meta.layout.trim() {
        "brand" => pages::render_brand(page, meta, base),
        "contact" => pages::render_contact(page, meta, base),
        "download" => pages_extra::render_download(page, meta, base),
        "feature" => pages_extra::render_feature(page, meta, base),
        "links" => pricing::render_links(page, meta, base),
        "pricing" => pricing::render_pricing(page, meta, base),
        _ => String::new(),
    }
}
