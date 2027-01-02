use jekyll_modootoday_core::{
    ChangelogRelease, DirectoryItem, HeroAction, HubCard, PageLayoutMeta, RoadmapItem,
};

use super::detail::parse as dt_parse;
use super::docs_extra::{apply_release, apply_roadmap, push_release_item};
use super::hero::parse_hero;
pub use super::home::is_parity_layout;
use super::hub::{apply_dir_item, directory_alias_defaults, is_dir_layout, parse_top};
use super::marketing::parse as mk_parse;
use super::post::{apply_card, feed_item, push_if, unq};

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
    if let Some((preset, filter)) = directory_alias_defaults(&m.layout) {
        (m.preset, m.filter) = (preset.into(), filter.into());
    }
    let (mut sec, mut in_a, mut cur) = ("", false, ("", 0usize));
    let (mut act, mut card): (Option<HeroAction>, Option<HubCard>) = (None, None);
    let (mut dir, mut rm): (Option<DirectoryItem>, Option<RoadmapItem>) = (None, None);
    let mut rel: Option<ChangelogRelease> = None;
    let (mut mk_st, mut dt_st) = (mk_parse::MkState::default(), dt_parse::DtState::default());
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
            mk_st.flush(&mut m);
            dt_st.flush(&mut m);
        }};
    }
    for raw in yaml.lines() {
        let t = raw.trim();
        if t.is_empty() || t.starts_with('#') {
            continue;
        }
        if !raw.starts_with([' ', '\t']) {
            flush!();
            (in_a, cur) = (false, ("", 0));
            sec = t
                .split_once(':')
                .map_or("", |(k, v)| parse_top(&mut m, k.trim(), v));
            continue;
        }
        let i = raw.len() - raw.trim_start().len();
        if sec.starts_with("mk_") {
            mk_parse::feed(sec, t, i, &mut m, &mut mk_st);
            continue;
        }
        if sec.starts_with("dt_") {
            dt_parse::feed(sec, t, &mut m, &mut dt_st);
            continue;
        }
        match sec {
            "hero" => parse_hero(&mut m, t, &mut in_a, &mut act),
            "cards" => feed_item(
                &mut cur,
                t,
                i,
                &mut card,
                &mut m.cards,
                |x| !x.title.is_empty(),
                c_app,
                noop,
            ),
            "news_sections" => {
                if let Some(x) = t.strip_prefix("- ") {
                    m.news_sections.push(unq(x));
                }
            }
            "items" if is_dir_layout(&m.layout) => feed_item(
                &mut cur,
                t,
                i,
                &mut dir,
                &mut m.directory_items,
                |x| !x.title.is_empty(),
                apply_dir_item,
                d_sub,
            ),
            "items" if m.layout == "roadmap" => feed_item(
                &mut cur,
                t,
                i,
                &mut rm,
                &mut m.roadmap_items,
                |x| !x.title.is_empty(),
                apply_roadmap,
                noop,
            ),
            "releases" => feed_item(
                &mut cur,
                t,
                i,
                &mut rel,
                &mut m.releases,
                |x| !x.version.is_empty(),
                apply_release,
                push_release_item,
            ),
            _ => {}
        }
    }
    flush!();
    m
}
