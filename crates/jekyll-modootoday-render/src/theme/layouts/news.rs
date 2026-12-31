use std::collections::BTreeSet;

use jekyll_modootoday_core::{escape_html, PageLayoutMeta, PostSummary};

use super::super::ThemePage;
use super::{render_card, slugify};

/// Renders `_layouts/news.html` parity markup (masthead, lead, secondary grid, latest, category sections).
pub fn render(
    page: &ThemePage<'_>,
    meta: &PageLayoutMeta,
    posts: &[PostSummary],
    base: &str,
) -> String {
    let mut out = String::from("<div class=\"mt-news\">");
    if !page.body_html.is_empty() {
        out.push_str(&format!(
            "<header class=\"mt-news-masthead mt-doc\">{}</header>",
            page.body_html
        ));
    }
    let cat_filter = meta.category.trim();
    let scoped: Vec<&PostSummary> = posts
        .iter()
        .filter(|p| {
            cat_filter.is_empty()
                || p.categories
                    .iter()
                    .any(|c| c.eq_ignore_ascii_case(cat_filter))
        })
        .collect();
    if scoped.is_empty() {
        out.push_str("<p class=\"mt-archive-empty\">No posts yet.</p></div>");
        return out;
    }
    if !cat_filter.is_empty() {
        let per = if meta.per_page == 0 {
            10
        } else {
            meta.per_page
        };
        out.push_str("<div class=\"mt-post-list\" data-variant=\"list\">");
        for (i, p) in scoped.iter().take(per).enumerate() {
            out.push_str(&render_card(p, base, "h2", i == 0, meta.show_excerpts));
        }
        out.push_str("</div></div>");
        return out;
    }

    let sec_n = meta.secondary.unwrap_or(4);
    let lat_n = meta.latest.unwrap_or(6);
    let lead = scoped
        .iter()
        .copied()
        .find(|p| p.featured)
        .unwrap_or(scoped[0]);
    let rest: Vec<&PostSummary> = scoped.into_iter().filter(|p| p.url != lead.url).collect();

    out.push_str("<div class=\"mt-news-top\" data-part=\"top\"><div class=\"mt-news-lead\" data-part=\"lead\">");
    out.push_str(&render_card(lead, base, "h2", true, meta.show_excerpts));
    out.push_str("</div><div class=\"mt-news-secondary\" data-part=\"secondary\">");
    if !rest.is_empty() && sec_n > 0 {
        out.push_str("<div class=\"mt-post-list\" data-variant=\"grid\">");
        for p in rest.iter().take(sec_n) {
            out.push_str(&render_card(p, base, "h3", false, false));
        }
        out.push_str("</div>");
    }
    out.push_str("</div></div>");

    if rest.len() > sec_n && lat_n > 0 {
        out.push_str(
            "<section class=\"mt-news-latest\" data-part=\"latest\" aria-labelledby=\"mt-news-latest\">\
             <h2 id=\"mt-news-latest\">Latest</h2><div class=\"mt-post-list\" data-variant=\"list\">",
        );
        for p in rest.iter().skip(sec_n).take(lat_n) {
            out.push_str(&render_card(p, base, "h3", false, false));
        }
        out.push_str("</div></section>");
    }

    let mut seen: BTreeSet<&str> = BTreeSet::new();
    seen.insert(lead.url.as_str());
    for p in rest.iter().take(sec_n.saturating_add(lat_n)) {
        seen.insert(p.url.as_str());
    }
    for sec in &meta.news_sections {
        let name = sec.trim();
        if name.is_empty() {
            continue;
        }
        let items: Vec<&PostSummary> = posts
            .iter()
            .filter(|p| !seen.contains(p.url.as_str()))
            .filter(|p| p.categories.iter().any(|c| c.eq_ignore_ascii_case(name)))
            .take(4)
            .collect();
        if items.is_empty() {
            continue;
        }
        for p in &items {
            seen.insert(p.url.as_str());
        }
        let slug = slugify(name);
        let cid = format!("mt-news-{slug}");
        out.push_str(&format!(
            "<section class=\"mt-news-section\" data-part=\"section\" data-category=\"{slug}\" \
             aria-labelledby=\"{cid}\"><h2 id=\"{cid}\">{}</h2>\
             <div class=\"mt-post-list\" data-variant=\"grid\">",
            escape_html(name)
        ));
        for p in items {
            out.push_str(&render_card(p, base, "h3", false, false));
        }
        out.push_str("</div></section>");
    }
    out.push_str("</div>");
    out
}
