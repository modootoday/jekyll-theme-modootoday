use crate::standalone::sections::SectionSpec;
use crate::standalone::sections_extra::mark_action_paragraphs;

pub(crate) fn slugify(s: &str) -> String {
    let (mut out, mut dash) = (String::with_capacity(s.len()), false);
    for ch in s.chars().flat_map(|c| c.to_lowercase()) {
        if ch.is_ascii_alphanumeric() {
            out.push(ch);
            dash = false;
        } else if !out.is_empty() && !dash {
            out.push('-');
            dash = true;
        }
    }
    out.trim_end_matches('-').to_owned()
}

const PRICING_RECOMMENDED: &str = "Recommended";
const PARAMS_REQUIRED: &str = "Required";
const GALLERY_CLOSE: &str = "Close";

/// Returns `true` when `c` is one of the showcase `c:` components handled by this module.
pub(crate) fn is_showcase_component(c: &str) -> bool {
    matches!(c, "pricing" | "linkcards" | "params" | "gallery")
}

/// Applies component-specific HTML transform matching `_includes/modootoday/markdown/c/*.html`.
pub(crate) fn transform_showcase(cc: &str, body: &str, spec: &SectionSpec) -> String {
    match cc {
        "pricing" => transform_pricing(body, spec.recommended),
        "linkcards" => transform_linkcards(body),
        "params" => transform_params(body),
        "gallery" => transform_gallery(body, spec.name.as_deref()),
        _ => body.to_owned(),
    }
}

/// Transforms `c: pricing` matching `_includes/modootoday/markdown/c/pricing.html`.
pub(crate) fn transform_pricing(body: &str, recommended: Option<usize>) -> String {
    let mut parts = body.split("\n<h3 ");
    let head = parts.next().unwrap_or("");
    let plans: Vec<&str> = parts.collect();
    if plans.is_empty() {
        return head.to_owned();
    }
    let mut out = String::with_capacity(body.len() + plans.len() * 64);
    out.push_str(head);
    out.push_str("\n<div class=\"mt-plans\">");
    for (i, q) in plans.into_iter().enumerate() {
        let is_rec = recommended == Some(i + 1);
        let (cls, flag) = if is_rec {
            (
                "mt-plan mt-plan-recommended",
                format!("<p class=\"mt-plan-flag\">{PRICING_RECOMMENDED}</p>"),
            )
        } else {
            ("mt-plan", String::new())
        };
        let (qh, rest) = q.split_once("</h3>").unwrap_or((q, ""));
        let qb = mark_action_paragraphs(rest);
        out.push_str(&format!(
            "\n<div class=\"{cls}\">{flag}<h3 {qh}</h3>{qb}</div>"
        ));
    }
    out.push_str("\n</div>");
    out
}

/// Transforms `c: linkcards` matching `_includes/modootoday/markdown/c/linkcards.html`.
pub(crate) fn transform_linkcards(body: &str) -> String {
    body.replace("</a> — ", "</a> ")
        .replace("</a> – ", "</a> ")
        .replace("</a> - ", "</a> ")
}

/// Transforms `c: params` matching `_includes/modootoday/markdown/c/params.html`.
pub(crate) fn transform_params(body: &str) -> String {
    let rq = format!("<span class=\"mt-param-required\">{PARAMS_REQUIRED}</span>");
    body.replace("<table>", "<table class=\"mt-table--stack\">")
        .replace("<th>", "<th scope=\"col\">")
        .replace(
            "<code class=\"language-plaintext highlighter-rouge\">required</code>",
            &rq,
        )
        .replace("<code>required</code>", &rq)
}

fn find_tag_end(s: &str) -> Option<usize> {
    let (mut quote, bytes) = (0u8, s.as_bytes());
    for (i, &b) in bytes.iter().enumerate() {
        if quote != 0 {
            if b == quote {
                quote = 0;
            }
        } else if b == b'"' || b == b'\'' {
            quote = b;
        } else if b == b'>' {
            return Some(i);
        }
    }
    None
}

/// Transforms `c: gallery` matching `_includes/modootoday/markdown/c/gallery.html`.
pub(crate) fn transform_gallery(body: &str, section_name: Option<&str>) -> String {
    let mut parts = body.split("<li><img ");
    let first = parts.next().unwrap_or("");
    let raw_id = section_name.filter(|s| !s.is_empty()).unwrap_or("gallery");
    let gid = slugify(raw_id);
    let gid = if gid.is_empty() { "gallery" } else { &gid };
    let mut out = String::with_capacity(body.len() + 128);
    out.push_str(first);
    for (i, g) in parts.enumerate() {
        let Some(gt) = find_tag_end(g) else {
            out.push_str("<li><img ");
            out.push_str(g);
            continue;
        };
        let (im_raw, rest) = (&g[..gt], &g[gt + 1..]);
        let im = im_raw.trim_end().trim_end_matches('/').trim_end();
        let mut attrs = im.to_owned();
        if !attrs.contains("loading=") {
            attrs.push_str(" loading=\"lazy\"");
        }
        if !attrs.contains("decoding=") {
            attrs.push_str(" decoding=\"async\"");
        }
        let id = format!("{gid}-{}", i + 1);
        out.push_str(&format!(
            "<li><a class=\"mt-gallery-thumb\" id=\"{id}-thumb\" href=\"#{id}\">\
             <img {attrs} /></a><a class=\"mt-lightbox\" id=\"{id}\" href=\"#{id}-thumb\" \
             aria-label=\"{GALLERY_CLOSE}\"><img {attrs} />\
             <span class=\"mt-lightbox-close\" aria-hidden=\"true\">{GALLERY_CLOSE}</span></a>{rest}"
        ));
    }
    out
}
