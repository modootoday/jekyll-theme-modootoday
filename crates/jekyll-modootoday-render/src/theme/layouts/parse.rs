use jekyll_modootoday_core::{
    ChangelogRelease, DirectoryItem, HeroAction, HubCard, PageLayoutMeta, RoadmapItem,
};

use super::docs_extra::{apply_release, apply_roadmap, push_release_item};
use super::home::parse_hero;
use super::hub::apply_dir_item;
use super::post::{apply_card, feed_item, list_val, push_if, unq};

pub const LAYOUT_NAMES: &[&str] = &[
    "home",
    "hub",
    "blog",
    "news",
    "directory",
    "archive",
    "changelog",
    "roadmap",
];

pub fn is_parity_layout(layout: &str) -> bool {
    LAYOUT_NAMES.contains(&layout.trim())
}

fn parse_top(m: &mut PageLayoutMeta, k: &str, rv: &str) -> &'static str {
    let v = unq(rv);
    match k {
        "variant" => m.variant = v,
        "featured" => m.featured = v.eq_ignore_ascii_case("true"),
        "kicker" => m.kicker = v,
        "list_title" => m.list_title = v,
        "show_excerpts" => m.show_excerpts = v.eq_ignore_ascii_case("true"),
        "per_page" => m.per_page = v.parse().unwrap_or(0),
        "archive_url" => m.archive_url = v,
        "secondary" => m.secondary = v.parse().ok(),
        "latest" => m.latest = v.parse().ok(),
        "category" => m.category = v,
        "tag" => m.tag = v,
        "archive" => m.archive_by = v,
        "filter" => m.filter = v,
        "preset" => m.preset = v,
        "hero" => return "hero",
        "cards" => return "cards",
        "items" => return "items",
        "releases" => return "releases",
        "news_sections" => {
            if !rv.trim().is_empty() {
                m.news_sections = list_val(rv);
            }
            return "news_sections";
        }
        _ => {}
    }
    ""
}

fn c_app(c: &mut HubCard, k: &str, v: &str) -> &'static str {
    apply_card(c, k, unq(v));
    ""
}
fn d_sub(d: &mut DirectoryItem, _: &str, v: String) {
    d.tags.push(v);
}
fn noop<T>(_: &mut T, _: &str, _: String) {}

/// Parses optional layout front-matter subset for all parity layouts without extra crates.
pub fn parse_layout_meta(yaml: &str, layout: &str) -> PageLayoutMeta {
    let mut m = PageLayoutMeta {
        layout: layout.trim().into(),
        ..Default::default()
    };
    let (mut sec, mut in_a, mut cur) = ("", false, ("", 0usize));
    let mut act: Option<HeroAction> = None;
    let mut card: Option<HubCard> = None;
    let mut dir: Option<DirectoryItem> = None;
    let mut rm: Option<RoadmapItem> = None;
    let mut rel: Option<ChangelogRelease> = None;
    macro_rules! flush {
        () => {{
            if let Some(h) = m.hero.as_mut() {
                push_if(&mut h.actions, &mut act, |x| {
                    !x.label.is_empty() || !x.url.is_empty()
                });
            }
            push_if(&mut m.cards, &mut card, |x| !x.title.is_empty());
            push_if(&mut m.directory_items, &mut dir, |x| !x.title.is_empty());
            push_if(&mut m.roadmap_items, &mut rm, |x| !x.title.is_empty());
            push_if(&mut m.releases, &mut rel, |x| !x.version.is_empty());
        }};
    }
    for raw in yaml.lines() {
        let t = raw.trim();
        if t.is_empty() || t.starts_with('#') {
            continue;
        }
        if !raw.starts_with(' ') {
            flush!();
            (in_a, cur) = (false, ("", 0));
            sec = t
                .split_once(':')
                .map_or("", |(k, v)| parse_top(&mut m, k.trim(), v));
            continue;
        }
        let i = raw.len() - raw.trim_start().len();
        macro_rules! fd {
            ($sl:expr, $out:expr, $ok:expr, $ap:expr, $sb:expr) => {
                feed_item(&mut cur, t, i, $sl, $out, $ok, $ap, $sb)
            };
        }
        match (sec, m.layout.as_str()) {
            ("hero", _) => parse_hero(&mut m, t, &mut in_a, &mut act),
            ("cards", _) => fd!(
                &mut card,
                &mut m.cards,
                |x| !x.title.is_empty(),
                c_app,
                noop
            ),
            ("news_sections", _) => {
                if let Some(x) = t.strip_prefix("- ") {
                    m.news_sections.push(unq(x));
                }
            }
            ("items", "directory") => fd!(
                &mut dir,
                &mut m.directory_items,
                |x| !x.title.is_empty(),
                apply_dir_item,
                d_sub
            ),
            ("items", "roadmap") => fd!(
                &mut rm,
                &mut m.roadmap_items,
                |x| !x.title.is_empty(),
                apply_roadmap,
                noop
            ),
            ("releases", _) => fd!(
                &mut rel,
                &mut m.releases,
                |x| !x.version.is_empty(),
                apply_release,
                push_release_item
            ),
            _ => {}
        }
    }
    flush!();
    m
}
