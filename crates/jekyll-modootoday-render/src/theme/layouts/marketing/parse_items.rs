use jekyll_modootoday_core::{
    BrandColor, ContactEntry, DetailLink, DownloadItem, FeatureItem, HeroAction, PageLayoutMeta,
    PricingPlan,
};

use super::super::post::{kv_pairs, unq};

#[derive(Default)]
pub(crate) struct MkState {
    pub action: Option<HeroAction>,
    pub color: Option<BrandColor>,
    pub asset: Option<DownloadItem>,
    pub contact: Option<ContactEntry>,
    pub download: Option<DownloadItem>,
    pub feature: Option<FeatureItem>,
    pub link: Option<DetailLink>,
    pub plan: Option<PricingPlan>,
    pub in_plan_cta: bool,
    pub in_plan_features: bool,
    pub in_form_fields: bool,
}

impl MkState {
    pub fn flush(&mut self, m: &mut PageLayoutMeta) {
        let mk = &mut m.marketing;
        macro_rules! push_ok {
            ($dst:expr, $slot:expr, $ok:expr) => {
                if let Some(x) = $slot.take().filter($ok) {
                    $dst.push(x);
                }
            };
        }
        push_ok!(mk.actions, self.action, |a| !a.label.is_empty()
            || !a.url.is_empty());
        push_ok!(mk.colors, self.color, |c| !c.name.is_empty()
            || !c.hex.is_empty());
        push_ok!(mk.assets, self.asset, |a| !a.label.is_empty()
            || !a.url.is_empty());
        push_ok!(mk.contacts, self.contact, |c| !c.label.is_empty()
            || !c.value.is_empty()
            || !c.url.is_empty());
        push_ok!(mk.downloads, self.download, |d| !d.label.is_empty()
            || !d.url.is_empty());
        push_ok!(mk.features, self.feature, |f| !f.title.is_empty());
        push_ok!(mk.links, self.link, |l| !l.label.is_empty()
            || !l.url.is_empty());
        push_ok!(mk.plans, self.plan, |p| !p.name.is_empty());
        (self.in_plan_cta, self.in_plan_features, self.in_form_fields) = (false, false, false);
    }
}

pub(crate) fn push_kv<T: Default>(
    t: &str,
    out: &mut Vec<T>,
    slot: &mut Option<T>,
    f: fn(&mut T, &str, String),
    ok: fn(&T) -> bool,
) {
    if let Some(item) = t.strip_prefix("- ") {
        if let Some(prev) = slot.take().filter(ok) {
            out.push(prev);
        }
        let mut x = T::default();
        for (k, v) in kv_pairs(item) {
            f(&mut x, &k, v);
        }
        *slot = Some(x);
    } else if let (Some(x), Some((k, v))) = (slot.as_mut(), t.split_once(':')) {
        f(x, k.trim(), unq(v));
    }
}

pub(crate) fn apply_dl(x: &mut DownloadItem, k: &str, v: String) {
    match k {
        "label" => x.label = v,
        "url" => x.url = v,
        "size" => x.size = v,
        "checksum" => x.checksum = v,
        "format" => x.format = v,
        "new_window" => x.new_window = v.eq_ignore_ascii_case("true"),
        _ => {}
    }
}
