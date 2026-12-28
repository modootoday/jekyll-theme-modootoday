use crate::standalone::section_parse::exclusive_attr;
use crate::standalone::sections::SectionSpec;

const FILETREE_LABEL: &str = "File tree";

/// Returns `true` when `c` is one of the extra `c:` components handled by this module.
pub(crate) fn is_extra_component(c: &str) -> bool {
    matches!(c, "filetree" | "details" | "quote" | "cta" | "timeline")
}

/// Applies component-specific HTML transform for extra `c:` components.
pub(crate) fn transform_extra(cc: &str, body: &str, spec: &SectionSpec, idx1: usize) -> String {
    match cc {
        "filetree" => transform_filetree(body, spec.collapse, spec.open),
        "details" => transform_details(body, spec, idx1),
        "quote" => transform_quote(body),
        "cta" => mark_action_paragraphs(body),
        _ => body.to_owned(),
    }
}

/// Transforms `c: details` and `c: faq` matching `_includes/modootoday/markdown/c/details.html`.
pub(crate) fn transform_details(body: &str, spec: &SectionSpec, idx1: usize) -> String {
    let dn = exclusive_attr(spec, idx1);
    let mut parts = body.split("\n<h3 ");
    let mut out = String::with_capacity(body.len() + 64);
    out.push_str(parts.next().unwrap_or(""));
    for q in parts {
        if let Some((qh, rest)) = q.split_once("</h3>") {
            out.push_str(&format!(
                "\n<details class=\"mt-details\"{dn}><summary><h3 {qh}</h3></summary>{rest}</details>"
            ));
        } else {
            out.push_str(&format!("\n<h3 {q}"));
        }
    }
    out
}

/// Transforms `c: filetree` matching `_includes/modootoday/markdown/c/filetree.html`.
pub(crate) fn transform_filetree(body: &str, collapse: bool, open: bool) -> String {
    let ul = format!("<ul aria-label=\"{FILETREE_LABEL}\">");
    let out = if let Some(pos) = body.find("<ul>") {
        let mut s = String::with_capacity(body.len() + ul.len());
        s.push_str(&body[..pos]);
        s.push_str(&ul);
        s.push_str(&body[pos + 4..]);
        s
    } else {
        body.to_owned()
    };
    if !collapse {
        return out;
    }
    let det = if open { "<details open>" } else { "<details>" };
    let mut parts = out.split("<li>");
    let mut res = String::with_capacity(out.len() + 64);
    res.push_str(parts.next().unwrap_or(""));
    let mut stack: Vec<bool> = Vec::new();
    for seg in parts {
        let head = seg.split("<ul>").next().unwrap_or(seg);
        let is_dir = seg.contains("<ul>") && !head.contains("</li>");
        let rest = if is_dir {
            let trimmed = head.trim();
            let owned = trimmed.contains("<p>").then(|| {
                trimmed
                    .replace("<p>", "")
                    .replace("</p>", "")
                    .trim()
                    .to_owned()
            });
            let lbl = owned.as_deref().unwrap_or(trimmed);
            stack.push(true);
            res.push_str(&format!("<li>{det}<summary>{lbl}</summary>"));
            &seg[head.len()..]
        } else {
            stack.push(false);
            res.push_str("<li>");
            seg
        };
        let mut chunks = rest.split("</li>").peekable();
        while let Some(c) = chunks.next() {
            res.push_str(c);
            if chunks.peek().is_some() {
                let close = if stack.pop().unwrap_or(false) {
                    "</details></li>"
                } else {
                    "</li>"
                };
                res.push_str(close);
            }
        }
    }
    res
}

/// Transforms `c: quote` matching `_includes/modootoday/markdown/c/quote.html`.
pub(crate) fn transform_quote(body: &str) -> String {
    let mut parts = body.split("<blockquote>");
    let mut out = String::with_capacity(body.len() + 48);
    out.push_str(parts.next().unwrap_or(""));
    for b in parts {
        let Some((inner, after)) = b.split_once("</blockquote>") else {
            out.push_str("<blockquote>");
            out.push_str(b);
            continue;
        };
        if let Some((_, tail)) = inner.rsplit_once("<p>— ") {
            let cap = tail.split("</p>").next().unwrap_or("");
            let cf = format!("<p>— {cap}</p>");
            let q_inner = inner.replace(&cf, "");
            let q_trim = q_inner.trim_end();
            out.push_str(&format!(
                "\n<figure class=\"mt-quote\"><blockquote>{q_trim}\n</blockquote><figcaption>— {cap}</figcaption></figure>{after}"
            ));
        } else {
            out.push_str("<blockquote>");
            out.push_str(b);
        }
    }
    out
}

/// Marks top-level link-only paragraphs as `p.mt-actions` matching `modootoday/actions.html`.
pub(crate) fn mark_action_paragraphs(body: &str) -> String {
    let joined = format!("\n{body}");
    let mut parts = joined.split("\n<p>");
    let mut out = String::with_capacity(joined.len() + 32);
    out.push_str(parts.next().unwrap_or(""));
    for seg in parts {
        let inner = seg.split("</p>").next().unwrap_or("").trim();
        let is_actions = inner.starts_with("<a ")
            && inner.ends_with("</a>")
            && inner
                .split("</a>")
                .all(|sg| sg.split("<a ").next().unwrap_or("").trim().is_empty());
        out.push_str(if is_actions {
            "\n<p class=\"mt-actions\">"
        } else {
            "\n<p>"
        });
        out.push_str(seg);
    }
    out.strip_prefix('\n').unwrap_or(&out).to_owned()
}
