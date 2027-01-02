use jekyll_modootoday_core::{ContactForm, HeroAction, PricingPlan};

use super::super::post::{kv_pairs, list_val, unq};
use super::parse::MkState;

pub(crate) fn feed_form(t: &str, form: &mut ContactForm, in_fields: &mut bool) {
    if let Some(item) = t.strip_prefix("- ").filter(|_| *in_fields) {
        form.fields.push(unq(item));
    } else if let Some((k, v)) = t.split_once(':') {
        match k.trim() {
            "action" => (*in_fields, form.action) = (false, unq(v)),
            "fields" => {
                let s = v.trim();
                *in_fields = s.is_empty();
                if !s.is_empty() {
                    form.fields = list_val(s);
                }
            }
            _ => {}
        }
    }
}

pub(crate) fn feed_plan(t: &str, indent: usize, out: &mut Vec<PricingPlan>, st: &mut MkState) {
    if let Some(item) = t.strip_prefix("- ") {
        if st.in_plan_features && indent >= 6 {
            if let Some(p) = st.plan.as_mut() {
                p.features.push(unq(item));
            }
            return;
        }
        if let Some(prev) = st.plan.take().filter(|p| !p.name.is_empty()) {
            out.push(prev);
        }
        (st.in_plan_cta, st.in_plan_features) = (false, false);
        let mut p = PricingPlan::default();
        for (k, v) in kv_pairs(item) {
            apply_plan_scalar(&mut p, &k, v);
        }
        st.plan = Some(p);
    } else if let (Some(p), Some((k, v))) = (st.plan.as_mut(), t.split_once(':')) {
        let key = k.trim();
        if st.in_plan_cta && indent >= 6 {
            let cta = p.cta.get_or_insert_with(HeroAction::default);
            match key {
                "label" => cta.label = unq(v),
                "url" => cta.url = unq(v),
                "new_window" => p.cta_new_window = unq(v).eq_ignore_ascii_case("true"),
                _ => {}
            }
            return;
        }
        (st.in_plan_cta, st.in_plan_features) = (false, false);
        match key {
            "features" => {
                st.in_plan_features = v.trim().is_empty();
                if !v.trim().is_empty() {
                    p.features = list_val(v);
                }
            }
            "cta" => {
                st.in_plan_cta = true;
                let cta = p.cta.get_or_insert_with(HeroAction::default);
                for (ck, cv) in kv_pairs(v) {
                    if ck == "label" {
                        cta.label = cv;
                    } else if ck == "url" {
                        cta.url = cv;
                    } else if ck == "new_window" {
                        p.cta_new_window = cv.eq_ignore_ascii_case("true");
                    }
                }
            }
            _ => apply_plan_scalar(p, key, unq(v)),
        }
    }
}

fn apply_plan_scalar(p: &mut PricingPlan, k: &str, v: String) {
    match k {
        "name" => p.name = v,
        "monthly" => p.monthly = v,
        "yearly" => p.yearly = v,
        "text" => p.text = v,
        "recommended" => p.recommended = v.eq_ignore_ascii_case("true"),
        _ => {}
    }
}
