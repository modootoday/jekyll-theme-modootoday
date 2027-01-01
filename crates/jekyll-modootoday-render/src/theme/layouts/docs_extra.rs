use jekyll_modootoday_core::{escape_html, ChangelogRelease, PageLayoutMeta, RoadmapItem};

use super::super::ThemePage;
use super::hub::{render_dx_head, safe_link};
use super::post::{list_val, unq};
use super::slugify;

const CL_CATS: &[(&str, &str)] = &[
    ("added", "Added"),
    ("changed", "Changed"),
    ("fixed", "Fixed"),
    ("removed", "Removed"),
    ("security", "Security"),
];
const RM_COLS: &[(&str, &str)] = &[("now", "Now"), ("next", "Next"), ("later", "Later")];

fn cat_vec<'a>(r: &'a mut ChangelogRelease, key: &str) -> Option<&'a mut Vec<String>> {
    match key {
        "added" => Some(&mut r.added),
        "changed" => Some(&mut r.changed),
        "fixed" => Some(&mut r.fixed),
        "removed" => Some(&mut r.removed),
        "security" => Some(&mut r.security),
        _ => None,
    }
}

pub(crate) fn apply_release(r: &mut ChangelogRelease, k: &str, raw_v: &str) -> &'static str {
    if let Some(&(ck, _)) = CL_CATS.iter().find(|(ck, _)| *ck == k) {
        if let Some(dst) = cat_vec(r, ck) {
            if !raw_v.trim().is_empty() {
                *dst = list_val(raw_v);
            }
        }
        return ck;
    }
    let v = unq(raw_v);
    match k {
        "version" => r.version = v,
        "date" => r.date = v,
        "url" => r.url = v,
        "new_window" => r.new_window = v.eq_ignore_ascii_case("true"),
        _ => {}
    }
    ""
}

pub(crate) fn push_release_item(r: &mut ChangelogRelease, cat: &str, item: String) {
    if let Some(dst) = cat_vec(r, cat) {
        dst.push(item);
    }
}

pub(crate) fn apply_roadmap(it: &mut RoadmapItem, k: &str, raw_v: &str) -> &'static str {
    let v = unq(raw_v);
    match k {
        "title" => it.title = v,
        "status" => it.status = v,
        "text" => it.text = v,
        "url" => it.url = v,
        "new_window" => it.new_window = v.eq_ignore_ascii_case("true"),
        _ => {}
    }
    ""
}

/// Renders `_layouts/changelog.html` parity markup with Keep-a-Changelog category sections.
pub fn render_changelog(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let mut out = format!(
        "<article aria-labelledby=\"mt-dx-title\">{}<div class=\"mt-dx-body\">{}</div>",
        render_dx_head(page, meta),
        page.body_html
    );
    for r in &meta.releases {
        let sl = slugify(&r.version);
        let id = if sl.is_empty() {
            "release".into()
        } else {
            format!("v{sl}")
        };
        let d = escape_html(r.date.trim());
        let dt = if d.is_empty() {
            String::new()
        } else {
            format!(" <time datetime=\"{d}\">{d}</time>")
        };
        out.push_str(&format!("<section class=\"mt-dx-release\" id=\"{id}\" aria-labelledby=\"{id}-h\"><h2 id=\"{id}-h\">{}{dt}</h2>", safe_link(&r.version, &r.url, r.new_window, base)));
        for ((key, label), items) in
            CL_CATS
                .iter()
                .zip([&r.added, &r.changed, &r.fixed, &r.removed, &r.security])
        {
            if !items.is_empty() {
                let lis: String = items
                    .iter()
                    .map(|i| format!("<li>{}</li>", escape_html(i)))
                    .collect();
                out.push_str(&format!(
                    "<h3 class=\"mt-dx-cat mt-dx-cat-{key}\">{label}</h3><ul>{lis}</ul>"
                ));
            }
        }
        out.push_str("</section>");
    }
    format!("{out}</article>")
}

/// Renders `_layouts/roadmap.html` parity markup (`now` / `next` / `later` columns with counts).
pub fn render_roadmap(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let mut out = format!(
        "<article aria-labelledby=\"mt-dx-title\">{}<div class=\"mt-dx-cols\">",
        render_dx_head(page, meta)
    );
    for &(key, label) in RM_COLS {
        let items: Vec<&RoadmapItem> = meta
            .roadmap_items
            .iter()
            .filter(|i| i.status.trim().eq_ignore_ascii_case(key))
            .collect();
        out.push_str(&format!("<section class=\"mt-dx-col mt-dx-col-{key}\" aria-labelledby=\"mt-dx-{key}\"><h2 id=\"mt-dx-{key}\">{label} <span class=\"mt-dx-count\">{}</span></h2><ul role=\"list\">", items.len()));
        for it in items {
            let txt = if it.text.trim().is_empty() {
                String::new()
            } else {
                format!("<p>{}</p>", escape_html(&it.text))
            };
            out.push_str(&format!(
                "<li><h3>{}</h3>{txt}</li>",
                safe_link(&it.title, &it.url, it.new_window, base)
            ));
        }
        out.push_str("</ul></section>");
    }
    format!(
        "{out}</div><div class=\"mt-dx-body\">{}</div></article>",
        page.body_html
    )
}
