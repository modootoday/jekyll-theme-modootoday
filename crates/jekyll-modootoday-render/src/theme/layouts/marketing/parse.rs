use jekyll_modootoday_core::{ContactForm, HeroAction, PageLayoutMeta};

use super::super::post::{kv_pairs, unq};
pub(crate) use super::parse_items::MkState;
use super::parse_items::{apply_dl, push_kv};
use super::parse_plan::{feed_form, feed_plan};

pub(crate) fn parse_top(m: &mut PageLayoutMeta, k: &str, rv: &str) -> Option<&'static str> {
    let v = unq(rv);
    let mk = &mut m.marketing;
    match k {
        "version" => mk.version = v,
        "date" => mk.date = v,
        "currency" => mk.currency = v,
        "image" if m.layout == "links" => mk.avatar = v,
        "actions" => return Some("mk_actions"),
        "colors" => return Some("mk_colors"),
        "assets" => return Some("mk_assets"),
        "contacts" => return Some("mk_contacts"),
        "form" => {
            mk.form.get_or_insert_with(ContactForm::default);
            return Some("mk_form");
        }
        "downloads" => return Some("mk_downloads"),
        "features" => return Some("mk_features"),
        "links" if m.layout == "links" => return Some("mk_links"),
        "plans" => return Some("mk_plans"),
        "cta" => {
            let mut a = mk.cta.take().unwrap_or_default();
            for (ck, cv) in kv_pairs(rv) {
                if ck == "label" {
                    a.label = cv;
                } else if ck == "url" {
                    a.url = cv;
                }
            }
            mk.cta = Some(a);
            return Some("mk_cta");
        }
        _ => return None,
    }
    Some("")
}

pub(crate) fn feed(sec: &str, t: &str, indent: usize, m: &mut PageLayoutMeta, st: &mut MkState) {
    let mk = &mut m.marketing;
    match sec {
        "mk_actions" => push_kv(
            t,
            &mut mk.actions,
            &mut st.action,
            |x, k, v| {
                if k == "label" {
                    x.label = v;
                } else if k == "url" {
                    x.url = v;
                }
            },
            |a| !a.label.is_empty() || !a.url.is_empty(),
        ),
        "mk_colors" => push_kv(
            t,
            &mut mk.colors,
            &mut st.color,
            |x, k, v| {
                if k == "name" {
                    x.name = v;
                } else if k == "hex" {
                    x.hex = v;
                }
            },
            |c| !c.name.is_empty() || !c.hex.is_empty(),
        ),
        "mk_assets" => push_kv(t, &mut mk.assets, &mut st.asset, apply_dl, |a| {
            !a.label.is_empty() || !a.url.is_empty()
        }),
        "mk_downloads" => push_kv(t, &mut mk.downloads, &mut st.download, apply_dl, |d| {
            !d.label.is_empty() || !d.url.is_empty()
        }),
        "mk_contacts" => push_kv(
            t,
            &mut mk.contacts,
            &mut st.contact,
            |x, k, v| match k {
                "label" => x.label = v,
                "value" => x.value = v,
                "url" => x.url = v,
                "new_window" => x.new_window = v.eq_ignore_ascii_case("true"),
                _ => {}
            },
            |c| !c.label.is_empty() || !c.value.is_empty() || !c.url.is_empty(),
        ),
        "mk_features" => push_kv(
            t,
            &mut mk.features,
            &mut st.feature,
            |x, k, v| {
                if k == "title" {
                    x.title = v;
                } else if k == "text" {
                    x.text = v;
                }
            },
            |f| !f.title.is_empty(),
        ),
        "mk_links" => push_kv(
            t,
            &mut mk.links,
            &mut st.link,
            |x, k, v| match k {
                "label" => x.label = v,
                "url" => x.url = v,
                "new_window" => x.new_window = v.eq_ignore_ascii_case("true"),
                _ => {}
            },
            |l| !l.label.is_empty() || !l.url.is_empty(),
        ),
        "mk_form" => feed_form(
            t,
            mk.form.get_or_insert_with(ContactForm::default),
            &mut st.in_form_fields,
        ),
        "mk_cta" => {
            if let Some((k, v)) = t.split_once(':') {
                let a = mk.cta.get_or_insert_with(HeroAction::default);
                if k.trim() == "label" {
                    a.label = unq(v);
                } else if k.trim() == "url" {
                    a.url = unq(v);
                }
            }
        }
        "mk_plans" => feed_plan(t, indent, &mut mk.plans, st),
        _ => {}
    }
}
