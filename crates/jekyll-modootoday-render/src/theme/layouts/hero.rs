use jekyll_modootoday_core::{escape_html, HeroAction, HeroImage, HeroSpec, PageLayoutMeta};

use super::post::{kv_pairs, unq};
use super::{safe_href, safe_resource_href};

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
        let (key, val) = (k.trim(), unq(v));
        fn img(h: &mut HeroSpec) -> &mut HeroImage {
            h.image.get_or_insert_with(HeroImage::default)
        }
        match (*in_a, key) {
            (true, "label") => {
                if let Some(a) = act.as_mut() {
                    a.label = val;
                }
            }
            (true, "url") => {
                if let Some(a) = act.as_mut() {
                    a.url = val;
                }
            }
            (_, "title") => (*in_a, h.title) = (false, val),
            (_, "text") => (*in_a, h.text) = (false, val),
            (_, "actions") => *in_a = true,
            (_, "image") => {
                *in_a = false;
                if val.is_empty() {
                    img(h);
                } else {
                    h.image = Some(HeroImage {
                        path: val,
                        ..Default::default()
                    });
                }
            }
            (false, "path") => img(h).path = val,
            (false, "alt") => img(h).alt = val,
            (false, "width") => img(h).width = val.parse().unwrap_or(0),
            (false, "height") => img(h).height = val.parse().unwrap_or(0),
            (false, "srcset") => img(h).srcset = val,
            _ => {}
        }
    }
}

fn sanitize_srcset(raw: &str, base: &str) -> String {
    raw.split(',')
        .filter_map(|part| {
            let mut it = part.split_whitespace();
            let u = safe_resource_href(it.next()?, base)?;
            let desc = it.collect::<Vec<_>>().join(" ");
            Some(if desc.is_empty() {
                u
            } else {
                format!("{u} {}", escape_html(&desc))
            })
        })
        .collect::<Vec<_>>()
        .join(", ")
}

/// Renders the optional `<header class="mt-hero">` block matching `pages/hero.html`.
pub(crate) fn render_hero(hero: &HeroSpec, base: &str) -> String {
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
    let img_html = hero
        .image
        .as_ref()
        .and_then(|im| {
            let src = safe_resource_href(&im.path, base)?;
            let (w, h) = (
                if im.width == 0 { 1024 } else { im.width },
                if im.height == 0 { 576 } else { im.height },
            );
            let ss = sanitize_srcset(&im.srcset, base);
            let ss_a = if ss.is_empty() {
                String::new()
            } else {
                format!(" srcset=\"{ss}\" sizes=\"100vw\"")
            };
            Some(format!(
                "<img class=\"mt-hero-media\" src=\"{src}\"{ss_a} alt=\"{}\" width=\"{w}\" height=\"{h}\" decoding=\"async\" fetchpriority=\"high\">",
                escape_html(&im.alt)
            ))
        })
        .unwrap_or_default();
    format!("<header class=\"mt-hero\"><h1 class=\"mt-hero-title\">{title}</h1>{text}{act_html}{img_html}</header>")
}
