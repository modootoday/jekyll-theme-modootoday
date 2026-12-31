use jekyll_modootoday_core::{HubCard, PageLayoutMeta, PostSummary};

use super::parse::{is_parity_layout, parse_layout_meta};

pub(crate) fn apply_card(c: &mut HubCard, k: &str, v: String) {
    match k {
        "title" => c.title = v,
        "text" => c.text = v,
        "url" => c.url = v,
        "new_window" => c.new_window = v.eq_ignore_ascii_case("true"),
        _ => {}
    }
}

pub(crate) fn unq(s: &str) -> String {
    let t = s.trim();
    let quoted =
        (t.starts_with('"') && t.ends_with('"')) || (t.starts_with('\'') && t.ends_with('\''));
    if t.len() >= 2 && quoted {
        t[1..t.len() - 1].to_owned()
    } else {
        t.to_owned()
    }
}

pub(crate) fn list_val(s: &str) -> Vec<String> {
    let t = s.trim();
    match t.strip_prefix('[').and_then(|x| x.strip_suffix(']')) {
        Some(b) => b.split(',').map(unq).filter(|v| !v.is_empty()).collect(),
        None if !t.is_empty() => t.split_whitespace().map(unq).collect(),
        None => Vec::new(),
    }
}

pub(crate) fn kv_pairs(item: &str) -> Vec<(String, String)> {
    let t = item.trim();
    if let Some(b) = t.strip_prefix('{').and_then(|x| x.strip_suffix('}')) {
        b.split(',')
            .filter_map(|p| {
                p.split_once(':')
                    .map(|(k, v)| (k.trim().to_owned(), unq(v)))
            })
            .collect()
    } else {
        t.split_once(':')
            .map(|(k, v)| vec![(k.trim().to_owned(), unq(v))])
            .unwrap_or_default()
    }
}

/// Optional layout metadata extracted only when `theme_shell` uses a parity layout.
pub(crate) fn maybe_layout_meta(
    yaml: &str,
    layout: &str,
    theme_shell: bool,
) -> Option<PageLayoutMeta> {
    (theme_shell && is_parity_layout(layout)).then(|| parse_layout_meta(yaml, layout))
}

/// Extracts a `PostSummary` for pages under `_posts/` or with `layout: post`.
pub fn parse_post_summary(
    rel: &str,
    url: &str,
    title: &str,
    desc: &str,
    lastmod: &str,
    yaml: &str,
    layout: &str,
) -> Option<PostSummary> {
    if !rel.starts_with("_posts/") && !rel.contains("/_posts/") && layout.trim() != "post" {
        return None;
    }
    let mut p = PostSummary {
        url: url.to_owned(),
        title: title.to_owned(),
        excerpt: desc.to_owned(),
        date: lastmod.to_owned(),
        ..Default::default()
    };
    let mut sec = "";
    for raw in yaml.lines() {
        let t = raw.trim();
        if t.is_empty() || t.starts_with('#') {
            continue;
        }
        if !raw.starts_with(' ') {
            sec = "";
            let Some((k, v)) = t.split_once(':') else {
                continue;
            };
            match k.trim() {
                "featured" => p.featured = unq(v).eq_ignore_ascii_case("true"),
                "date" => p.date = unq(v),
                "excerpt" => p.excerpt = unq(v),
                "category" => p.categories = vec![unq(v)],
                "categories" => {
                    sec = "cat";
                    if !v.trim().is_empty() {
                        p.categories = list_val(v);
                    }
                }
                "tags" => {
                    sec = "tag";
                    if !v.trim().is_empty() {
                        p.tags = list_val(v);
                    }
                }
                _ => {}
            }
        } else if let Some(item) = t.strip_prefix("- ") {
            if sec == "cat" {
                p.categories.push(unq(item));
            } else if sec == "tag" {
                p.tags.push(unq(item));
            }
        }
    }
    Some(p)
}
