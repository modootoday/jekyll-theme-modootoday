use jekyll_modootoday_core::{escape_html, PageLayoutMeta, PostSummary};

use super::super::ThemePage;
use super::hub::safe_link;
use super::{norm_variant, safe_href};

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

/// Filters posts by optional `category` and `tag` front matter values.
fn filter_posts<'a>(posts: &'a [PostSummary], cat: &str, tag: &str) -> Vec<&'a PostSummary> {
    let c = cat.trim();
    let t = tag.trim();
    posts
        .iter()
        .filter(|p| c.is_empty() || p.categories.iter().any(|x| x.eq_ignore_ascii_case(c)))
        .filter(|p| t.is_empty() || p.tags.iter().any(|x| x.eq_ignore_ascii_case(t)))
        .collect()
}

/// Renders `_layouts/blog.html` parity markup (`mt-blog`, variant, featured card, empty state, pager).
pub fn render(
    page: &ThemePage<'_>,
    meta: &PageLayoutMeta,
    posts: &[PostSummary],
    base: &str,
    crumb: &str,
) -> String {
    let variant = norm_variant(&meta.variant);
    let featured = meta.featured || variant == "magazine";
    let per_page = if meta.per_page == 0 {
        10
    } else {
        meta.per_page
    };
    let filtered = filter_posts(posts, &meta.category, &meta.tag);
    let has_more = filtered.len() > per_page;

    let mut out = format!("<div class=\"mt-blog\" data-variant=\"{variant}\">{crumb}");
    if !page.body_html.is_empty() {
        out.push_str(&format!(
            "<header class=\"mt-blog-intro mt-doc\">{}</header>",
            page.body_html
        ));
    }
    if filtered.is_empty() {
        out.push_str("<p class=\"mt-archive-empty\">No posts yet.</p>");
    } else {
        out.push_str(&format!(
            "<div class=\"mt-post-list\" data-variant=\"{variant}\">"
        ));
        for (i, p) in filtered.iter().take(per_page).enumerate() {
            out.push_str(&render_card(
                p,
                base,
                "h2",
                featured && i == 0,
                meta.show_excerpts,
            ));
        }
        out.push_str("</div>");
    }
    if has_more {
        if let Some(href) = safe_href(&meta.archive_url, base) {
            out.push_str(&format!(
                "<nav class=\"mt-pagination\" aria-label=\"Pagination\">\
                 <a class=\"mt-next\" rel=\"next\" href=\"{href}\">Older posts</a></nav>"
            ));
        }
    }
    out.push_str("</div>");
    out
}
