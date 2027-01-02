use std::collections::BTreeMap;

use jekyll_modootoday_core::{escape_html, PageLayoutMeta, PostSummary};

use super::super::ThemePage;
use super::hub::{directory_alias_defaults, safe_link};
use super::slugify;

/// Renders `_layouts/directory.html` parity markup (`mt-dir`, card grid, preset/filter hooks).
pub fn render_directory(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let (ap, af) = directory_alias_defaults(&meta.layout).unwrap_or(("", ""));
    let ps = slugify(if meta.preset.trim().is_empty() {
        ap
    } else {
        &meta.preset
    });
    let pre = if ps.is_empty() { "cards" } else { &ps };
    let flt = if meta.filter.trim().is_empty() {
        af
    } else {
        meta.filter.trim()
    };
    let fa = if flt.is_empty() {
        String::new()
    } else {
        format!(" data-filter=\"{}\"", escape_html(flt))
    };
    let h1 = if !page.title.trim().is_empty() && !page.body_html.contains("<h1") {
        format!("<h1>{}</h1>", escape_html(page.title))
    } else {
        String::new()
    };
    let mut out = format!(
        "{h1}{}<div class=\"mt-dir mt-dir-{pre}\" data-preset=\"{pre}\"{fa}>",
        page.body_html
    );
    if meta.directory_items.is_empty() {
        return format!("{out}<p class=\"mt-dir-empty\">No items yet.</p></div>");
    }
    out.push_str("<ul class=\"mt-dir-grid\" role=\"list\">");
    for it in &meta.directory_items {
        let mv = match pre {
            "jobs" => &it.location,
            "sponsors" => &it.tier,
            "integrations" => &it.category,
            "events" if !it.date.is_empty() => &it.date,
            _ => [&it.role, &it.category, &it.location, &it.tier, &it.date]
                .into_iter()
                .find(|s| !s.trim().is_empty())
                .unwrap_or(&it.role),
        };
        let p_opt = |c, v: &str| {
            let t = v.trim();
            if t.is_empty() {
                String::new()
            } else {
                format!("<p class=\"{c}\">{}</p>", escape_html(t))
            }
        };
        let (hd, mh, th) = (
            safe_link(&it.title, &it.url, it.new_window, base),
            p_opt("mt-dir-meta", mv),
            p_opt("mt-dir-text", &it.text),
        );
        let tg = if it.tags.is_empty() || pre == "sponsors" {
            String::new()
        } else {
            let s: String = it
                .tags
                .iter()
                .map(|t| format!("<span>{}</span>", escape_html(t)))
                .collect();
            format!("<p class=\"mt-dir-tags\">{s}</p>")
        };
        out.push_str(&format!("<li class=\"mt-dir-item\"><div class=\"mt-dir-body\"><h2 class=\"mt-dir-title\">{hd}</h2>{mh}{th}{tg}</div></li>"));
    }
    format!("{out}</ul></div>")
}

/// Renders `_layouts/archive.html` parity markup grouped by `tags`, `categories`, or `years`.
pub fn render_archive(
    page: &ThemePage<'_>,
    meta: &PageLayoutMeta,
    posts: &[PostSummary],
    base: &str,
    crumb: &str,
) -> String {
    let (by, aria) = match meta.archive_by.trim().to_ascii_lowercase().as_str() {
        "categories" => ("categories", "Categories"),
        "years" => ("years", "Years"),
        _ => ("tags", "Tags"),
    };
    let mut out = format!(
        "{crumb}{}<div class=\"mt-archive\" data-by=\"{by}\">",
        page.body_html
    );
    let mut grp: BTreeMap<String, (String, Vec<&PostSummary>)> = BTreeMap::new();
    for p in posts {
        let d = p.date.trim();
        let yr =
            (d.len() >= 4 && d.as_bytes()[..4].iter().all(u8::is_ascii_digit)).then(|| &d[..4]);
        let ts: Vec<&str> = match by {
            "categories" => p.categories.iter().map(String::as_str).collect(),
            "years" => yr.into_iter().collect(),
            _ => p.tags.iter().map(String::as_str).collect(),
        };
        for t in ts.into_iter().map(str::trim).filter(|s| !s.is_empty()) {
            grp.entry(t.to_ascii_lowercase())
                .or_insert_with(|| (t.to_owned(), Vec::new()))
                .1
                .push(p);
        }
    }
    if grp.is_empty() {
        return format!("{out}<p class=\"mt-archive-empty\">No posts yet.</p></div>");
    }
    let ord: Vec<_> = if by == "years" {
        grp.into_values().rev().collect()
    } else {
        grp.into_values().collect()
    };
    let (mut secs, pfx) = (String::new(), if by == "years" { "year" } else { by });
    out.push_str(&format!(
        "<nav class=\"mt-archive-index\" aria-label=\"{aria}\"><ul>"
    ));
    for (label, mut items) in ord {
        items.sort_by(|a, b| (&b.date, &a.url).cmp(&(&a.date, &b.url)));
        let (id, esc, n) = (
            format!("{pfx}-{}", slugify(&label)),
            escape_html(&label),
            items.len(),
        );
        out.push_str(&format!("<li><a class=\"mt-badge mt-badge-tag\" data-variant=\"tag\" href=\"#{id}\">{esc} <span class=\"mt-archive-count\">{n}</span></a></li>"));
        secs.push_str(&format!("<section class=\"mt-archive-group\" aria-labelledby=\"{id}\"><h2 id=\"{id}\">{esc}</h2><ul class=\"mt-archive-list\">"));
        for p in items {
            let d = escape_html(p.date.trim());
            let dt = if d.is_empty() {
                String::new()
            } else {
                format!("<time datetime=\"{d}\">{d}</time> ")
            };
            secs.push_str(&format!(
                "<li>{dt}{}</li>",
                safe_link(&p.title, &p.url, false, base)
            ));
        }
        secs.push_str("</ul></section>");
    }
    format!("{out}</ul></nav>{secs}</div>")
}
