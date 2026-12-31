use jekyll_modootoday_core::{escape_html, PageLayoutMeta};

use super::super::ThemePage;
use super::safe_href;

/// Renders `_layouts/hub.html` parity markup (`mt-dx-hub` header, card grid, body).
pub fn render(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let mut out =
        String::from("<article aria-labelledby=\"mt-dx-title\"><header class=\"mt-dx-head\">");
    if !meta.kicker.trim().is_empty() {
        out.push_str(&format!(
            "<p class=\"mt-dx-kicker\">{}</p>",
            escape_html(meta.kicker.trim())
        ));
    }
    out.push_str(&format!(
        "<h1 id=\"mt-dx-title\">{}</h1>",
        escape_html(page.title)
    ));
    if !page.description.trim().is_empty() {
        out.push_str(&format!(
            "<p class=\"mt-dx-lead\">{}</p>",
            escape_html(page.description)
        ));
    }
    out.push_str("</header>");
    if !meta.cards.is_empty() {
        out.push_str("<ul class=\"mt-dx-cards\" role=\"list\">");
        for c in &meta.cards {
            let title = escape_html(&c.title);
            let link = match safe_href(&c.url, base) {
                Some(href) => {
                    let tgt = if c.new_window {
                        " target=\"_blank\" rel=\"noopener noreferrer\""
                    } else {
                        ""
                    };
                    format!("<a href=\"{href}\"{tgt}>{title}</a>")
                }
                None => title,
            };
            let desc = if c.text.trim().is_empty() {
                String::new()
            } else {
                format!("<p>{}</p>", escape_html(&c.text))
            };
            out.push_str(&format!("<li><h2>{link}</h2>{desc}</li>"));
        }
        out.push_str("</ul>");
    }
    out.push_str("<div class=\"mt-dx-body\">");
    out.push_str(page.body_html);
    out.push_str("</div></article>");
    out
}
