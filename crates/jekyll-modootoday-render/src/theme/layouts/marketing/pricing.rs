use jekyll_modootoday_core::{escape_html, PageLayoutMeta};

use super::super::super::ThemePage;
use super::super::{safe_href, safe_resource_href};
use super::{link_attrs, render_head};

/// Renders `_layouts/links.html` parity markup.
pub(crate) fn render_links(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let mut out = String::from("<article aria-labelledby=\"mt-mk-title\">");
    if let Some(src) = safe_resource_href(&meta.marketing.avatar, base) {
        out.push_str(&format!(
            "<img class=\"mt-mk-avatar\" src=\"{src}\" alt=\"\" width=\"96\" height=\"96\" decoding=\"async\">"
        ));
    }
    out.push_str(&render_head(page, meta, base));
    if !meta.marketing.links.is_empty() {
        out.push_str("<ul class=\"mt-mk-linklist\" role=\"list\">");
        for l in &meta.marketing.links {
            if let Some(href) = safe_href(&l.url, base) {
                out.push_str(&format!(
                    "<li><a href=\"{href}\"{}>{}</a></li>",
                    link_attrs(l.new_window),
                    escape_html(&l.label)
                ));
            }
        }
        out.push_str("</ul>");
    }
    format!(
        "{out}<div class=\"mt-mk-body\">{}</div></article>",
        page.body_html
    )
}

/// Renders `_layouts/pricing.html` parity markup with CSS-only monthly/yearly toggle.
pub(crate) fn render_pricing(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let has_yearly = meta
        .marketing
        .plans
        .iter()
        .any(|p| !p.yearly.trim().is_empty());
    let cur = escape_html(&meta.marketing.currency);
    let mut out = format!(
        "<article aria-labelledby=\"mt-mk-title\">{}<div class=\"mt-mk-pricing-box\">",
        render_head(page, meta, base)
    );
    if has_yearly {
        out.push_str(
            "<input class=\"mt-sr-only mt-bill-m\" type=\"radio\" name=\"mt-billing\" id=\"mt-bill-m\" checked>\
             <input class=\"mt-sr-only mt-bill-y\" type=\"radio\" name=\"mt-billing\" id=\"mt-bill-y\">\
             <div class=\"mt-mk-billing\" role=\"group\" aria-label=\"Billing\">\
             <label for=\"mt-bill-m\">Monthly</label><label for=\"mt-bill-y\">Yearly</label></div>",
        );
    }
    out.push_str("<div class=\"mt-plans\">");
    for p in &meta.marketing.plans {
        let cls = if p.recommended {
            "mt-plan mt-plan-recommended"
        } else {
            "mt-plan"
        };
        let flag = if p.recommended {
            "<p class=\"mt-plan-flag\">Popular</p>"
        } else {
            ""
        };
        let name = escape_html(&p.name);
        let mo = escape_html(&p.monthly);
        let yr_raw = p.yearly.trim();
        let price_m = if yr_raw.is_empty() {
            format!("<span class=\"mt-price-m\"><strong>{cur}{mo}</strong></span>")
        } else {
            format!("<span class=\"mt-price-m\"><strong>{cur}{mo}</strong> / monthly</span>")
        };
        let price_y = if yr_raw.is_empty() {
            String::new()
        } else {
            format!(
                "<span class=\"mt-price-y\"><strong>{cur}{}</strong> / yearly</span>",
                escape_html(yr_raw)
            )
        };
        let desc = if p.text.trim().is_empty() {
            String::new()
        } else {
            format!("<p>{}</p>", escape_html(&p.text))
        };
        let feats = if p.features.is_empty() {
            String::new()
        } else {
            let items: String = p
                .features
                .iter()
                .map(|f| format!("<li>{}</li>", escape_html(f)))
                .collect();
            format!("<ul>{items}</ul>")
        };
        let cta = p.cta.as_ref().and_then(|c| {
            safe_href(&c.url, base).map(|href| {
                format!(
                    "<p class=\"mt-actions\"><a href=\"{href}\"{}>{}<span class=\"mt-sr-only\">: {name}</span></a></p>",
                    link_attrs(p.cta_new_window),
                    escape_html(&c.label)
                )
            })
        }).unwrap_or_default();
        out.push_str(&format!(
            "<div class=\"{cls}\">{flag}<h2>{name}</h2><p class=\"mt-mk-price\">{price_m}{price_y}</p>{desc}{feats}{cta}</div>"
        ));
    }
    format!(
        "{out}</div></div><div class=\"mt-mk-body\">{}</div></article>",
        page.body_html
    )
}
