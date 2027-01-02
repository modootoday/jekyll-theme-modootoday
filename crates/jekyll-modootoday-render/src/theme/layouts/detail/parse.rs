use jekyll_modootoday_core::{DetailLink, HeroImage, PageLayoutMeta};

use super::super::post::{kv_pairs, list_val, unq};
pub(crate) use super::parse_fields::feed;

#[derive(Default)]
pub(crate) struct DtState {
    pub link: Option<DetailLink>,
    pub sal_min: String,
    pub sal_max: String,
    pub sal_cur: String,
    pub sal_unit: String,
    pub tkt_price: String,
    pub tkt_cur: String,
}

impl DtState {
    pub fn flush(&mut self, m: &mut PageLayoutMeta) {
        if let Some(l) = self
            .link
            .take()
            .filter(|x| !x.label.is_empty() || !x.url.is_empty())
        {
            m.detail.links.push(l);
        }
        if m.detail.salary.is_empty() && (!self.sal_min.is_empty() || !self.sal_max.is_empty()) {
            let mut s = match (self.sal_min.is_empty(), self.sal_max.is_empty()) {
                (false, false) if self.sal_min == self.sal_max => self.sal_min.clone(),
                (false, false) => format!("{}–{}", self.sal_min, self.sal_max),
                (false, true) => format!("From {}", self.sal_min),
                (true, false) => format!("Up to {}", self.sal_max),
                _ => String::new(),
            };
            if !self.sal_cur.is_empty() {
                s.push(' ');
                s.push_str(&self.sal_cur);
            }
            if !self.sal_unit.is_empty() {
                s.push_str(" / ");
                s.push_str(&self.sal_unit.to_ascii_lowercase());
            }
            m.detail.salary = s;
        }
        if m.detail.price.is_empty() && !self.tkt_price.is_empty() {
            m.detail.price = if self.tkt_price == "0" {
                "Free".to_owned()
            } else if self.tkt_cur.is_empty() {
                self.tkt_price.clone()
            } else {
                format!("{} {}", self.tkt_price, self.tkt_cur)
            };
        }
    }
}

pub(crate) fn parse_top(m: &mut PageLayoutMeta, k: &str, rv: &str) -> Option<&'static str> {
    let v = unq(rv);
    let d = &mut m.detail;
    match k {
        "image" => {
            if !v.is_empty() {
                d.image = Some(HeroImage {
                    path: v,
                    ..Default::default()
                });
            }
            return Some("dt_image");
        }
        "client" => d.client = v,
        "role" => d.role = v,
        "year" => d.year = v,
        "stack" => {
            if !rv.trim().is_empty() {
                d.stack = list_val(rv);
            }
            return Some("dt_stack");
        }
        "links" => return Some("dt_links"),
        "location" => d.location = v,
        "employment" => {
            if !rv.trim().is_empty() {
                d.employment = list_val(rv);
            }
            return Some("dt_emp");
        }
        "salary" => {
            if !v.is_empty() {
                d.salary = v;
            }
            return Some("dt_salary");
        }
        "date" => d.date = v,
        "deadline" => d.deadline = v,
        "apply" => d.apply = v,
        "starts" => d.starts = v,
        "ends" => d.ends = v,
        "venue" => d.venue = v,
        "address" => d.address = v,
        "online" => d.online = v,
        "tickets" => return Some("dt_tickets"),
        "season" => d.season = v,
        "episode" => d.episode = v,
        "duration" => d.duration = v,
        "audio" => d.audio = v,
        "transcript" => d.transcript = v,
        "cta" => {
            let mut a = d.cta.take().unwrap_or_default();
            for (ck, cv) in kv_pairs(rv) {
                if ck == "label" {
                    a.label = cv;
                } else if ck == "url" {
                    a.url = cv;
                }
            }
            d.cta = Some(a);
            return Some("dt_cta");
        }
        _ => return None,
    }
    Some("")
}
