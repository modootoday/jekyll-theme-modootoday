use jekyll_modootoday_core::{escape_html, PageLayoutMeta, PostSummary};

use super::super::ThemePage;
use super::hero::render_hero;
use super::{norm_variant, render_card};

fn has_dyn_hero_key(line: &str) -> bool {
    let mut s = line;
    while let Some(pos) = s.find(':') {
        let key = s[..pos]
            .rsplit(|c: char| c.is_whitespace() || matches!(c, '{' | '}' | ',' | '[' | ']'))
            .next()
            .unwrap_or("")
            .trim_matches(['"', '\'', '-']);
        if matches!(key, "visual" | "c" | "script" | "bleed" | "chrome") {
            return true;
        }
        s = &s[pos + 1..];
    }
    false
}

/// Returns `true` when top-level `hero:` uses only native fields and is not scalar `false`.
pub fn hero_is_native(yaml_header: &str) -> bool {
    let (mut found, mut in_hero) = (false, false);
    for line in yaml_header.lines() {
        let t = line.trim();
        if t.is_empty() || t.starts_with('#') {
            continue;
        }
        if !line.starts_with([' ', '\t']) {
            if let Some((k, v)) = t.split_once(':') {
                if k.trim() == "hero" {
                    let val = v.trim().trim_matches(['"', '\'']);
                    if val.eq_ignore_ascii_case("false") || has_dyn_hero_key(v) {
                        return false;
                    }
                    found = true;
                    in_hero = true;
                } else {
                    in_hero = false;
                }
            } else {
                in_hero = false;
            }
            continue;
        }
        if in_hero && has_dyn_hero_key(t) {
            return false;
        }
    }
    found
}

/// Returns `true` when `layout` is natively rendered by the standalone theme-shell pipeline.
pub fn is_parity_layout(layout: &str) -> bool {
    matches!(
        layout.trim(),
        "home"
            | "hub"
            | "blog"
            | "news"
            | "directory"
            | "archive"
            | "changelog"
            | "roadmap"
            | "events"
            | "integrations"
            | "jobs"
            | "portfolio"
            | "sponsors"
            | "team"
            | "brand"
            | "contact"
            | "download"
            | "feature"
            | "links"
            | "pricing"
            | "detail"
            | "project"
            | "case-study"
            | "job"
            | "event"
            | "episode"
    )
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
