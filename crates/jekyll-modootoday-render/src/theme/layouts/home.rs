use jekyll_modootoday_core::{escape_html, HeroAction, HeroSpec, PageLayoutMeta, PostSummary};

use super::super::ThemePage;
use super::post::{kv_pairs, unq};
use super::{norm_variant, render_card, safe_href};

pub(crate) fn parse_hero(
    m: &mut PageLayoutMeta,
    t: &str,
    in_a: &mut bool,
    act: &mut Option<HeroAction>,
) {
    let h = m.hero.get_or_insert_with(HeroSpec::default);
    if let Some(item) = t.strip_prefix("- ").filter(|_| *in_a) {
        if let Some(prev) = act
            .take()
            .filter(|x| !x.label.is_empty() || !x.url.is_empty())
        {
            h.actions.push(prev);
        }
        let mut a = HeroAction::default();
        for (k, v) in kv_pairs(item) {
            if k == "label" {
                a.label = v;
            } else if k == "url" {
                a.url = v;
            }
        }
        *act = Some(a);
    } else if let Some((k, v)) = t.split_once(':') {
        match (*in_a, k.trim()) {
            (true, "label") => {
                if let Some(a) = act.as_mut() {
                    a.label = unq(v);
                }
            }
            (true, "url") => {
                if let Some(a) = act.as_mut() {
                    a.url = unq(v);
                }
            }
            (_, "title") => (*in_a, h.title) = (false, unq(v)),
            (_, "text") => (*in_a, h.text) = (false, unq(v)),
            (_, "actions") => *in_a = true,
            _ => {}
        }
    }
}

/// Renders the optional `<header class="mt-hero">` block matching `pages/hero.html`.
fn render_hero(hero: &HeroSpec, base: &str) -> String {
    if hero.title.trim().is_empty() {
        return String::new();
    }
    let title = escape_html(&hero.title);
    let text = if hero.text.trim().is_empty() {
        String::new()
    } else {
        format!("<p class=\"mt-hero-text\">{}</p>", escape_html(&hero.text))
    };
    let mut actions = String::new();
    for a in &hero.actions {
        if let Some(href) = safe_href(&a.url, base) {
            actions.push_str(&format!("<a href=\"{href}\">{}</a>", escape_html(&a.label)));
        }
    }
    let act_html = if actions.is_empty() {
        String::new()
    } else {
        format!("<p class=\"mt-actions\">{actions}</p>")
    };
    format!("<header class=\"mt-hero\"><h1 class=\"mt-hero-title\">{title}</h1>{text}{act_html}</header>")
}

/// Renders `_layouts/home.html` parity markup (hero, body, optional post list).
pub fn render(
    page: &ThemePage<'_>,
    meta: &PageLayoutMeta,
    posts: &[PostSummary],
    base: &str,
) -> String {
    let mut out = String::new();
    let has_hero = meta
        .hero
        .as_ref()
        .is_some_and(|h| !h.title.trim().is_empty());
    if let Some(hero) = &meta.hero {
        out.push_str(&render_hero(hero, base));
    }
    if !has_hero && !page.title.trim().is_empty() && !page.body_html.contains("<h1") {
        out.push_str(&format!("<h1>{}</h1>", escape_html(page.title)));
    }
    out.push_str(page.body_html);
    if !posts.is_empty() {
        let variant = norm_variant(&meta.variant);
        let heading = if meta.list_title.trim().is_empty() {
            "Latest posts"
        } else {
            meta.list_title.trim()
        };
        let limit = if meta.per_page == 0 {
            10
        } else {
            meta.per_page
        };
        out.push_str(&format!(
            "<section class=\"mt-blog mt-home-posts\" data-variant=\"{variant}\" \
             aria-labelledby=\"mt-home-posts-title\"><h2 id=\"mt-home-posts-title\">{}</h2>\
             <div class=\"mt-post-list\" data-variant=\"{variant}\">",
            escape_html(heading)
        ));
        for p in posts.iter().take(limit) {
            out.push_str(&render_card(p, base, "h3", false, meta.show_excerpts));
        }
        out.push_str("</div></section>");
    }
    out
}
