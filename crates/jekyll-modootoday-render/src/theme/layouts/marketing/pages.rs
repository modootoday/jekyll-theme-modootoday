use jekyll_modootoday_core::{escape_html, PageLayoutMeta};

use super::super::super::ThemePage;
use super::super::{safe_href, safe_resource_href};
use super::{link_attrs, render_head};

fn safe_hex(raw: &str) -> &str {
    let t = raw.trim();
    let Some(hex) = t.strip_prefix('#') else {
        return "#888888";
    };
    if matches!(hex.len(), 3 | 4 | 6 | 8) && hex.bytes().all(|b| b.is_ascii_hexdigit()) {
        t
    } else {
        "#888888"
    }
}

/// Renders `_layouts/brand.html` parity markup with strict hex allowlist on SVG fills.
pub(crate) fn render_brand(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let mut out = format!(
        "<article aria-labelledby=\"mt-mk-title\">{}",
        render_head(page, meta, base)
    );
    if !meta.marketing.colors.is_empty() {
        out.push_str("<section aria-labelledby=\"mt-brand-colors\"><h2 id=\"mt-brand-colors\">Colors</h2><ul class=\"mt-mk-swatches\" role=\"list\">");
        for c in &meta.marketing.colors {
            let fill = safe_hex(&c.hex);
            out.push_str(&format!(
                "<li><svg class=\"mt-mk-chip\" viewBox=\"0 0 1 1\" preserveAspectRatio=\"none\" aria-hidden=\"true\" focusable=\"false\"><rect width=\"1\" height=\"1\" fill=\"{fill}\"/></svg><strong>{}</strong> <code>{}</code></li>",
                escape_html(&c.name),
                escape_html(&c.hex)
            ));
        }
        out.push_str("</ul></section>");
    }
    if !meta.marketing.assets.is_empty() {
        out.push_str("<section aria-labelledby=\"mt-brand-assets\"><h2 id=\"mt-brand-assets\">Assets</h2><ul class=\"mt-mk-files\" role=\"list\">");
        for a in &meta.marketing.assets {
            let fmt = if a.format.trim().is_empty() {
                String::new()
            } else {
                format!(" <span>{}</span>", escape_html(&a.format))
            };
            let lbl = escape_html(&a.label);
            if let Some(href) = safe_href(&a.url, base) {
                out.push_str(&format!(
                    "<li><a href=\"{href}\"{} download>{lbl}</a>{fmt}</li>",
                    link_attrs(a.new_window)
                ));
            } else {
                out.push_str(&format!("<li>{lbl}{fmt}</li>"));
            }
        }
        out.push_str("</ul></section>");
    }
    format!(
        "{out}<div class=\"mt-mk-body\">{}</div></article>",
        page.body_html
    )
}

/// Renders `_layouts/contact.html` parity markup with validated form action and field names.
pub(crate) fn render_contact(page: &ThemePage<'_>, meta: &PageLayoutMeta, base: &str) -> String {
    let mut out = format!(
        "<article aria-labelledby=\"mt-mk-title\">{}<div class=\"mt-mk-body\">{}</div>",
        render_head(page, meta, base),
        page.body_html
    );
    let form_action = meta
        .marketing
        .form
        .as_ref()
        .and_then(|f| safe_resource_href(&f.action, base));
    if !meta.marketing.contacts.is_empty() {
        let cls = if form_action.is_some() {
            "mt-mk-contacts mt-mk-contacts--form"
        } else {
            "mt-mk-contacts"
        };
        out.push_str(&format!("<dl class=\"{cls}\">"));
        for c in &meta.marketing.contacts {
            let safe_u = safe_href(&c.url, base);
            let txt = if c.value.trim().is_empty() {
                if safe_u.is_some() {
                    &c.url
                } else {
                    continue;
                }
            } else {
                &c.value
            };
            let dd = safe_u.map_or_else(
                || escape_html(txt),
                |href| {
                    format!(
                        "<a href=\"{href}\"{}>{}</a>",
                        link_attrs(c.new_window),
                        escape_html(txt)
                    )
                },
            );
            out.push_str(&format!(
                "<div><dt>{}</dt><dd>{dd}</dd></div>",
                escape_html(&c.label)
            ));
        }
        out.push_str("</dl>");
    }
    if let (Some(form), Some(action)) = (&meta.marketing.form, form_action) {
        let defaults = ["name", "email", "message"];
        let fields: Vec<&str> = if form.fields.is_empty() {
            defaults.to_vec()
        } else {
            form.fields.iter().map(String::as_str).collect()
        };
        out.push_str(&format!(
            "<form class=\"mt-mk-form\" action=\"{action}\" method=\"post\" aria-labelledby=\"mt-mk-title\">"
        ));
        for raw_f in fields {
            let f: String = raw_f
                .trim()
                .chars()
                .filter(|c| c.is_ascii_alphanumeric() || *c == '_' || *c == '-')
                .collect();
            if f.is_empty() {
                continue;
            }
            let lbl = match f.as_str() {
                "name" => "Name",
                "email" => "Email",
                _ => "Message",
            };
            let ctrl = if f == "message" {
                format!("<textarea id=\"mt-f-{f}\" name=\"{f}\" rows=\"6\" required></textarea>")
            } else {
                let ty = if f == "email" { "email" } else { "text" };
                format!(
                    "<input id=\"mt-f-{f}\" name=\"{f}\" type=\"{ty}\" autocomplete=\"{f}\" required>"
                )
            };
            out.push_str(&format!(
                "<p><label for=\"mt-f-{f}\">{lbl}</label>{ctrl}</p>"
            ));
        }
        out.push_str("<p><button class=\"mt-mk-btn\" type=\"submit\">Send</button></p></form>");
    }
    format!("{out}</article>")
}
