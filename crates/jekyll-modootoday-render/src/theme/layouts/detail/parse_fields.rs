use jekyll_modootoday_core::{DetailLink, HeroAction, HeroImage, PageLayoutMeta};

use super::super::post::{kv_pairs, unq};
use super::parse::DtState;

pub(crate) fn feed(sec: &str, t: &str, m: &mut PageLayoutMeta, st: &mut DtState) {
    let d = &mut m.detail;
    match sec {
        "dt_image" => {
            if let Some((k, v)) = t.split_once(':') {
                let img = d.image.get_or_insert_with(HeroImage::default);
                match k.trim() {
                    "path" => img.path = unq(v),
                    "alt" => img.alt = unq(v),
                    "width" => img.width = unq(v).parse().unwrap_or(0),
                    "height" => img.height = unq(v).parse().unwrap_or(0),
                    "srcset" => img.srcset = unq(v),
                    _ => {}
                }
            }
        }
        "dt_stack" => {
            if let Some(x) = t.strip_prefix("- ") {
                d.stack.push(unq(x));
            }
        }
        "dt_emp" => {
            if let Some(x) = t.strip_prefix("- ") {
                d.employment.push(unq(x));
            }
        }
        "dt_links" => feed_link(t, &mut d.links, &mut st.link),
        "dt_salary" => {
            if let Some((k, v)) = t.split_once(':') {
                match k.trim() {
                    "min" => st.sal_min = unq(v),
                    "max" => st.sal_max = unq(v),
                    "currency" => st.sal_cur = unq(v),
                    "unit" => st.sal_unit = unq(v),
                    _ => {}
                }
            }
        }
        "dt_tickets" => {
            if let Some((k, v)) = t.split_once(':') {
                match k.trim() {
                    "price" => st.tkt_price = unq(v),
                    "currency" => st.tkt_cur = unq(v),
                    "url" => d.tickets_url = unq(v),
                    _ => {}
                }
            }
        }
        "dt_cta" => {
            if let Some((k, v)) = t.split_once(':') {
                let a = d.cta.get_or_insert_with(HeroAction::default);
                if k.trim() == "label" {
                    a.label = unq(v);
                } else if k.trim() == "url" {
                    a.url = unq(v);
                }
            }
        }
        _ => {}
    }
}

fn feed_link(t: &str, out: &mut Vec<DetailLink>, slot: &mut Option<DetailLink>) {
    if let Some(item) = t.strip_prefix("- ") {
        if let Some(prev) = slot
            .take()
            .filter(|l| !l.label.is_empty() || !l.url.is_empty())
        {
            out.push(prev);
        }
        let mut l = DetailLink::default();
        for (k, v) in kv_pairs(item) {
            apply_link(&mut l, &k, v);
        }
        *slot = Some(l);
    } else if let (Some(l), Some((k, v))) = (slot.as_mut(), t.split_once(':')) {
        apply_link(l, k.trim(), unq(v));
    }
}

fn apply_link(l: &mut DetailLink, k: &str, v: String) {
    match k {
        "label" => l.label = v,
        "url" => l.url = v,
        "new_window" => l.new_window = v.eq_ignore_ascii_case("true"),
        _ => {}
    }
}
