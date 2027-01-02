pub mod facts;
pub mod parse;
pub mod parse_fields;

use jekyll_modootoday_core::{escape_html, DetailMeta, PageLayoutMeta};

use super::super::ThemePage;
use super::{safe_href, safe_resource_href};

pub(crate) fn is_detail_layout(layout: &str) -> bool {
    matches!(
        layout.trim(),
        "detail" | "project" | "case-study" | "job" | "event" | "episode"
    )
}

pub(crate) fn detail_kind(layout: &str) -> &'static str {
    match layout.trim() {
        "project" => "project",
        "case-study" => "case-study",
        "job" => "job",
        "event" => "event",
        "episode" => "episode",
        _ => "item",
    }
}

/// Renders `_includes/modootoday/detail/cover.html` with `--fit` when `0 < width < 1152`.
fn render_cover(d: &DetailMeta, base: &str) -> String {
    let Some(img) = d.image.as_ref() else {
        return String::new();
    };
    let Some(src) = safe_resource_href(&img.path, base) else {
        return String::new();
    };
    let fit = if img.width > 0 && img.width < 1152 {
        " mt-detail-cover--fit"
    } else {
        ""
    };
    let dims = if img.width > 0 && img.height > 0 {
        format!(" width=\"{}\" height=\"{}\"", img.width, img.height)
    } else {
        String::new()
    };
    format!(
        "<figure class=\"mt-detail-cover{fit}\"><img src=\"{src}\" alt=\"{}\"{dims} decoding=\"async\" fetchpriority=\"high\"></figure>",
        escape_html(&img.alt)
    )
}

/// Renders `_includes/modootoday/detail/cta.html` parity markup.
fn render_cta(kind: &str, title: &str, d: &DetailMeta, base: &str) -> String {
    let mut a = String::new();
    let esc_t = escape_html(title);
    if kind == "job" {
        if let Some(href) = safe_href(&d.apply, base) {
            a.push_str(&format!("<a class=\"mt-detail-btn\" href=\"{href}\">Apply<span class=\"mt-sr-only\">: {esc_t}</span></a>"));
        }
    }
    if kind == "event" {
        if let Some(href) = safe_href(&d.tickets_url, base) {
            a.push_str(&format!("<a class=\"mt-detail-btn\" href=\"{href}\">Tickets<span class=\"mt-sr-only\">: {esc_t}</span></a>"));
        }
    }
    if let Some(cta) = d.cta.as_ref() {
        if let Some(href) = safe_href(&cta.url, base) {
            a.push_str(&format!(
                "<a class=\"mt-detail-btn\" href=\"{href}\">{}</a>",
                escape_html(&cta.label)
            ));
        }
    }
    if a.is_empty() {
        String::new()
    } else {
        format!("<p class=\"mt-detail-cta\">{a}</p>")
    }
}

/// Renders `_includes/modootoday/detail/page.html` parity markup for base `detail` + 5 kinds.
pub fn render(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let kind = detail_kind(&meta.layout);
    let d = &meta.detail;
    let kicker_txt = if kind == "episode" && !d.episode.trim().is_empty() {
        let ep = format!("Episode {}", d.episode.trim());
        if d.season.trim().is_empty() {
            ep
        } else {
            format!("Season {} · {ep}", d.season.trim())
        }
    } else {
        meta.kicker.trim().to_owned()
    };
    let kicker = if kicker_txt.is_empty() {
        String::new()
    } else {
        format!(
            "<p class=\"mt-detail-kicker\">{}</p>",
            escape_html(&kicker_txt)
        )
    };
    let lead = if page.description.trim().is_empty() {
        String::new()
    } else {
        format!(
            "<p class=\"mt-detail-lead\">{}</p>",
            escape_html(page.description)
        )
    };
    let cover = render_cover(d, base);
    let facts_dl = facts::render_facts(kind, d, base);
    let media = if kind == "episode" {
        safe_resource_href(&d.audio, base).map_or_else(String::new, |audio| {
            let cap = safe_href(&d.transcript, base).map_or_else(String::new, |tr| {
                format!("<figcaption><a href=\"{tr}\">Transcript</a></figcaption>")
            });
            format!(
                "<figure class=\"mt-detail-media\"><audio controls preload=\"metadata\" src=\"{audio}\" aria-label=\"Listen: {}\"></audio>{cap}</figure>",
                escape_html(page.title)
            )
        })
    } else {
        String::new()
    };
    let cta = render_cta(kind, page.title, d, base);
    format!(
        "<article class=\"mt-detail-page mt-detail-{kind}\" aria-labelledby=\"mt-detail-title\">\
         <header class=\"mt-detail-head\">{kicker}<h1 id=\"mt-detail-title\">{}</h1>{lead}</header>\
         {cover}{facts_dl}{media}<div class=\"mt-detail-body\">{}</div>{cta}</article>",
        escape_html(page.title),
        page.body_html
    )
}
