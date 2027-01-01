use jekyll_modootoday_core::{escape_html, DirectoryItem, PageLayoutMeta};

use super::super::ThemePage;
use super::post::{list_val, unq};
use super::safe_href;

pub(crate) fn apply_dir_item(it: &mut DirectoryItem, k: &str, raw_v: &str) -> &'static str {
    let v = unq(raw_v);
    match k {
        "title" | "name" => it.title = v,
        "text" => it.text = v,
        "url" => it.url = v,
        "category" => it.category = v,
        "role" | "subtitle" => it.role = v,
        "location" => it.location = v,
        "tier" => it.tier = v,
        "date" => it.date = v,
        "new_window" => it.new_window = v.eq_ignore_ascii_case("true"),
        "tags" => {
            if !raw_v.trim().is_empty() {
                it.tags = list_val(raw_v);
            }
            return "tags";
        }
        _ => {}
    }
    ""
}

/// Renders an escaped anchor when `url` passes `safe_href`, else plain escaped text.
pub(crate) fn safe_link(title: &str, url: &str, new_win: bool, base: &str) -> String {
    let esc = escape_html(title);
    safe_href(url, base).map_or(esc.clone(), |h| {
        let t = if new_win {
            " target=\"_blank\" rel=\"noopener noreferrer\""
        } else {
            ""
        };
        format!("<a href=\"{h}\"{t}>{esc}</a>")
    })
}

/// Renders the shared `<header class="mt-dx-head">` block for `hub`, `changelog`, and `roadmap`.
pub(crate) fn render_dx_head(page: &ThemePage<'_>, meta: &PageLayoutMeta) -> String {
    let k = meta.kicker.trim();
    let kicker = if k.is_empty() {
        String::new()
    } else {
        format!("<p class=\"mt-dx-kicker\">{}</p>", escape_html(k))
    };
    let lead = if page.description.trim().is_empty() {
        String::new()
    } else {
        format!(
            "<p class=\"mt-dx-lead\">{}</p>",
            escape_html(page.description)
        )
    };
    format!(
        "<header class=\"mt-dx-head\">{kicker}<h1 id=\"mt-dx-title\">{}</h1>{lead}</header>",
        escape_html(page.title)
    )
}

/// Renders `_layouts/hub.html` parity markup (`mt-dx-hub` header, card grid, body).
pub fn render(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let mut out = format!(
        "<article aria-labelledby=\"mt-dx-title\">{}",
        render_dx_head(page, meta)
    );
    if !meta.cards.is_empty() {
        out.push_str("<ul class=\"mt-dx-cards\" role=\"list\">");
        for c in &meta.cards {
            let link = safe_link(&c.title, &c.url, c.new_window, base);
            let desc = if c.text.trim().is_empty() {
                String::new()
            } else {
                format!("<p>{}</p>", escape_html(&c.text))
            };
            out.push_str(&format!("<li><h2>{link}</h2>{desc}</li>"));
        }
        out.push_str("</ul>");
    }
    format!(
        "{out}<div class=\"mt-dx-body\">{}</div></article>",
        page.body_html
    )
}
