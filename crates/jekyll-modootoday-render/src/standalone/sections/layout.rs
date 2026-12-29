use jekyll_modootoday_core::escape_html;

use super::{valid_https_endpoint, SectionCtx, SectionSpec};

const TABS_LABEL: &str = "Options";
const INSTALL_BTN: &str = "Install";
const INSTALL_HINT: &str = "Your browser can also install this site from its menu or share sheet.";
const SUBSCRIBE_EMAIL: &str = "Email address";
const SUBSCRIBE_SUBMIT: &str = "Subscribe";
const WEBMCP_ATTRS: &str = " toolname=\"subscribe_updates\" \
     tooldescription=\"Subscribe an email address for site updates\"";

/// Returns `true` when `c` is one of the layout/form `c:` components handled by this module.
pub(crate) fn is_layout_component(c: &str) -> bool {
    matches!(c, "install" | "subscribe" | "tabs" | "accordion" | "split")
}

/// Returns extra `<section>` classes and attributes for `tabs`, `accordion`, and `split`.
pub(crate) fn section_layout_attrs(
    cc: Option<&str>,
    spec: Option<&SectionSpec>,
    ctx: &SectionCtx,
) -> (String, String) {
    let mut cls = String::new();
    let mut attrs = String::new();
    match (cc, spec) {
        (Some("tabs"), Some(s)) => {
            attrs.push_str(&format!(" data-tabs data-tabs-label=\"{TABS_LABEL}\""));
            if let Some(g) = s.group.as_deref().filter(|g| !g.is_empty()) {
                attrs.push_str(&format!(" data-tabs-group=\"{}\"", escape_html(g)));
            }
            match ctx.tabs_sync.as_deref().map(str::trim) {
                Some("true") => {
                    let scope = escape_html(&ctx.baseurl);
                    attrs.push_str(&format!(
                        " data-tabs-sync=\"true\" data-tabs-scope=\"{scope}\""
                    ));
                }
                Some("page") => attrs.push_str(" data-tabs-sync=\"page\""),
                _ => {}
            }
        }
        (Some("accordion"), Some(s)) => match s.exclusive.as_deref() {
            Some("true") => attrs.push_str(" data-accordion-exclusive=\"true\""),
            Some(v) if !v.is_empty() && !v.eq_ignore_ascii_case("false") => {
                attrs.push_str(&format!(" data-accordion-exclusive=\"{}\"", escape_html(v)));
            }
            _ => {}
        },
        (Some("split"), Some(s)) => {
            if s.side.as_deref() == Some("start") {
                cls.push_str(" mt-split-start");
            }
            if s.ratio.as_deref() == Some("5:7") {
                cls.push_str(" mt-split-5-7");
            }
        }
        _ => {}
    }
    (cls, attrs)
}

/// Transforms `c: install` matching `_includes/modootoday/markdown/c/install.html`.
pub(crate) fn transform_install(body: &str) -> String {
    format!(
        "{body}\n<button type=\"button\" class=\"mt-install\" hidden>{INSTALL_BTN}</button>\n\
         <p class=\"mt-install-hint\">{INSTALL_HINT}</p>"
    )
}

/// Transforms `c: subscribe` matching `_includes/modootoday/markdown/c/subscribe.html`.
pub(crate) fn transform_subscribe(body: &str, idx1: usize, ctx: &SectionCtx) -> String {
    let Some(action) = ctx
        .subscribe_action
        .as_deref()
        .filter(|u| valid_https_endpoint(u))
    else {
        return body.to_owned();
    };
    let method = ctx
        .subscribe_method
        .as_deref()
        .filter(|m| !m.is_empty())
        .unwrap_or("post");
    let field = ctx
        .subscribe_field
        .as_deref()
        .filter(|f| !f.is_empty())
        .unwrap_or("email");
    let wmcp = if ctx.webmcp { WEBMCP_ATTRS } else { "" };
    let fid = format!("mt-subscribe-{idx1}");
    format!(
        "{body}\n<form class=\"mt-subscribe\" action=\"{}\" method=\"{}\"{wmcp}>\
         <label for=\"{fid}\">{SUBSCRIBE_EMAIL}</label>\
         <input id=\"{fid}\" type=\"email\" name=\"{}\" autocomplete=\"email\" required>\
         <button type=\"submit\">{SUBSCRIBE_SUBMIT}</button></form>",
        escape_html(action),
        escape_html(method),
        escape_html(field),
    )
}

/// Transforms `c: split` matching `_includes/modootoday/markdown/split.html`.
pub(crate) fn transform_split(body: &str, spec: &SectionSpec) -> String {
    let full = format!("<h2 {body}");
    let extracted = (spec.visual.as_deref() == Some("code"))
        .then(|| extract_first_code_block(&full))
        .flatten();
    if let Some((b, code)) = extracted {
        let term = spec.chrome.as_deref() == Some("terminal");
        let t_cls = if term { " mt-split-terminal" } else { "" };
        let bar = if term {
            "<div class=\"mt-split-bar\" aria-hidden=\"true\"><span></span><span></span><span></span></div>"
        } else {
            ""
        };
        format!(
            "<div class=\"mt-section-in\"><div class=\"mt-section-body\">{b}</div>\
             <div class=\"mt-section-visual mt-split-code{t_cls}\">{bar}{code}</div></div>"
        )
    } else {
        format!("<div class=\"mt-section-in\"><div class=\"mt-section-body\">{full}</div></div>")
    }
}

fn extract_first_code_block(b: &str) -> Option<(String, String)> {
    const MT_CODE: &str = "<div class=\"mt-code\">";
    const LANG: &str = "<div class=\"language-";
    let pt = b.find(MT_CODE).unwrap_or(b.len());
    let pl = b.find(LANG).unwrap_or(b.len());
    let (pos, end) = if pt < pl {
        (pt, "</code></pre></div></div></div>")
    } else if pl < b.len() {
        (pl, "</code></pre></div></div>")
    } else {
        return None;
    };
    let rest = &b[pos..];
    let end_pos = rest.find(end)? + end.len();
    let code = rest[..end_pos].to_owned();
    let mut body = String::with_capacity(b.len() - end_pos);
    body.push_str(&b[..pos]);
    body.push_str(&rest[end_pos..]);
    Some((body, code))
}
