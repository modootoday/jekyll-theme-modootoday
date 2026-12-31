use jekyll_modootoday_core::{HeroAction, HeroSpec, HubCard, PageLayoutMeta};

use super::post::{apply_card, kv_pairs, list_val, unq};

pub const LAYOUT_NAMES: &[&str] = &["home", "hub", "blog", "news"];

pub fn is_parity_layout(layout: &str) -> bool {
    LAYOUT_NAMES.contains(&layout.trim())
}

fn push_hero_act(h: &mut Option<HeroSpec>, act: &mut Option<HeroAction>) {
    if let Some(x) = act
        .take()
        .filter(|x| !x.label.is_empty() || !x.url.is_empty())
    {
        h.get_or_insert_with(HeroSpec::default).actions.push(x);
    }
}

fn push_card(cs: &mut Vec<HubCard>, c: &mut Option<HubCard>) {
    if let Some(x) = c.take().filter(|x| !x.title.is_empty()) {
        cs.push(x);
    }
}

fn parse_top(m: &mut PageLayoutMeta, k: &str, raw_v: &str) -> &'static str {
    let val = unq(raw_v);
    match k {
        "variant" => m.variant = val,
        "featured" => m.featured = val.eq_ignore_ascii_case("true"),
        "kicker" => m.kicker = val,
        "list_title" => m.list_title = val,
        "show_excerpts" => m.show_excerpts = val.eq_ignore_ascii_case("true"),
        "per_page" => m.per_page = val.parse().unwrap_or(0),
        "archive_url" => m.archive_url = val,
        "secondary" => m.secondary = val.parse().ok(),
        "latest" => m.latest = val.parse().ok(),
        "category" => m.category = val,
        "tag" => m.tag = val,
        "hero" => return "hero",
        "cards" => return "cards",
        "news_sections" => {
            if !raw_v.trim().is_empty() {
                m.news_sections = list_val(raw_v);
            }
            return "news_sections";
        }
        _ => {}
    }
    ""
}

fn parse_hero_line(
    m: &mut PageLayoutMeta,
    t: &str,
    in_act: &mut bool,
    act: &mut Option<HeroAction>,
) {
    let h = m.hero.get_or_insert_with(HeroSpec::default);
    if let Some(item) = t.strip_prefix("- ") {
        if *in_act {
            push_hero_act(&mut m.hero, act);
            let mut a = HeroAction::default();
            for (pk, pv) in kv_pairs(item) {
                match pk.as_str() {
                    "label" => a.label = pv,
                    "url" => a.url = pv,
                    _ => {}
                }
            }
            *act = Some(a);
        }
        return;
    }
    let Some((k, v)) = t.split_once(':') else {
        return;
    };
    match (*in_act, k.trim()) {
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
        (_, "title") => {
            *in_act = false;
            h.title = unq(v);
        }
        (_, "text") => {
            *in_act = false;
            h.text = unq(v);
        }
        (_, "actions") => *in_act = true,
        _ => {}
    }
}

/// Parses optional layout front-matter subset (`home`, `hub`, `blog`, `news`) without extra crates.
pub fn parse_layout_meta(yaml: &str, layout: &str) -> PageLayoutMeta {
    let mut m = PageLayoutMeta {
        layout: layout.trim().to_owned(),
        ..Default::default()
    };
    let (mut sec, mut in_act) = ("", false);
    let (mut act, mut card): (Option<HeroAction>, Option<HubCard>) = (None, None);
    for raw in yaml.lines() {
        let t = raw.trim();
        if t.is_empty() || t.starts_with('#') {
            continue;
        }
        if !raw.starts_with(' ') {
            push_hero_act(&mut m.hero, &mut act);
            push_card(&mut m.cards, &mut card);
            in_act = false;
            sec = t
                .split_once(':')
                .map_or("", |(k, v)| parse_top(&mut m, k.trim(), v));
            continue;
        }
        match sec {
            "hero" => parse_hero_line(&mut m, t, &mut in_act, &mut act),
            "cards" => {
                if let Some(item) = t.strip_prefix("- ") {
                    push_card(&mut m.cards, &mut card);
                    let mut c = HubCard::default();
                    for (pk, pv) in kv_pairs(item) {
                        apply_card(&mut c, &pk, pv);
                    }
                    card = Some(c);
                } else if let (Some(c), Some((k, v))) = (card.as_mut(), t.split_once(':')) {
                    apply_card(c, k.trim(), unq(v));
                }
            }
            "news_sections" => {
                if let Some(item) = t.strip_prefix("- ") {
                    m.news_sections.push(unq(item));
                }
            }
            _ => {}
        }
    }
    push_hero_act(&mut m.hero, &mut act);
    push_card(&mut m.cards, &mut card);
    m
}
