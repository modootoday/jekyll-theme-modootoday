use jekyll_modootoday_core::{escape_html, PageLayoutMeta};

use super::super::super::ThemePage;
use super::super::safe_href;
use super::{link_attrs, render_head};

fn truncate_chars(s: &str, max: usize) -> String {
    if s.chars().count() <= max {
        return s.to_owned();
    }
    let mut out: String = s.chars().take(max.saturating_sub(3)).collect();
    out.push_str("...");
    out
}

/// Renders `_layouts/download.html` parity markup.
pub(crate) fn render_download(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let mut out = format!(
        "<article aria-labelledby=\"mt-mk-title\">{}",
        render_head(page, meta, base)
    );
    if !meta.marketing.version.trim().is_empty() {
        let v = escape_html(meta.marketing.version.trim());
        let dt = if meta.marketing.date.trim().is_empty() {
            String::new()
        } else {
            let d = escape_html(meta.marketing.date.trim());
            format!(" · <time datetime=\"{d}\">{d}</time>")
        };
        out.push_str(&format!(
            "<p class=\"mt-mk-meta\">Version <strong>{v}</strong>{dt}</p>"
        ));
    }
    if !meta.marketing.downloads.is_empty() {
        out.push_str(
            "<table class=\"mt-mk-table\"><caption class=\"mt-sr-only\">Download</caption><tbody>",
        );
        for d in &meta.marketing.downloads {
            let lbl = escape_html(&d.label);
            let chk = if d.checksum.trim().is_empty() {
                String::new()
            } else {
                format!(
                    "<code>{}</code>",
                    escape_html(&truncate_chars(d.checksum.trim(), 24))
                )
            };
            let btn = safe_href(&d.url, base).map_or_else(String::new, |href| {
                format!(
                    "<a class=\"mt-mk-btn\" href=\"{href}\"{} download>Download<span class=\"mt-sr-only\">: {lbl}</span></a>",
                    link_attrs(d.new_window)
                )
            });
            out.push_str(&format!(
                "<tr><th scope=\"row\">{lbl}</th><td>{}</td><td>{chk}</td><td>{btn}</td></tr>",
                escape_html(&d.size)
            ));
        }
        out.push_str("</tbody></table>");
    }
    format!(
        "{out}<div class=\"mt-mk-body\">{}</div></article>",
        page.body_html
    )
}

/// Renders `_layouts/feature.html` parity markup.
pub(crate) fn render_feature(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let mut out = format!(
        "<article aria-labelledby=\"mt-mk-title\">{}",
        render_head(page, meta, base)
    );
    if !meta.marketing.features.is_empty() {
        out.push_str("<ul class=\"mt-mk-grid\" role=\"list\">");
        for f in &meta.marketing.features {
            let text = if f.text.trim().is_empty() {
                String::new()
            } else {
                format!("<p>{}</p>", escape_html(&f.text))
            };
            out.push_str(&format!(
                "<li><h2>{}</h2>{text}</li>",
                escape_html(&f.title)
            ));
        }
        out.push_str("</ul>");
    }
    out.push_str(&format!(
        "<div class=\"mt-mk-body\">{}</div>",
        page.body_html
    ));
    if let Some(cta) = meta.marketing.cta.as_ref() {
        if let Some(href) = safe_href(&cta.url, base) {
            out.push_str(&format!(
                "<p class=\"mt-mk-actions mt-mk-end\"><a class=\"mt-mk-btn\" href=\"{href}\">{}</a></p>",
                escape_html(&cta.label)
            ));
        }
    }
    format!("{out}</article>")
}
