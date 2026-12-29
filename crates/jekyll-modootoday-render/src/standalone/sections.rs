use jekyll_modootoday_core::escape_html;

pub use crate::standalone::section_parse::parse_sections_yaml;
use crate::standalone::section_parse::sections_are_native;
use crate::standalone::sections_extra::{is_extra_component, transform_details, transform_extra};
use crate::standalone::sections_showcase::{is_showcase_component, transform_showcase};

/// Parsed entry from a page's front matter `sections:` list.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct SectionSpec {
    pub component: Option<String>,
    pub name: Option<String>,
    pub cols: Option<u8>,
    pub exclusive: Option<String>,
    pub badge: Option<String>,
    pub collapse: bool,
    pub open: bool,
    pub recommended: Option<usize>,
}

/// Returns `true` when a `c:` component is rendered natively with Liquid parity.
pub fn is_supported_component(c: &str) -> bool {
    matches!(c, "callout" | "cards" | "features" | "steps" | "faq")
        || is_extra_component(c)
        || is_showcase_component(c)
}

/// Renders HTML body sections matching `_includes/modootoday/markdown/sections.html`.
pub fn render_sections(content: &str, sections: &[SectionSpec]) -> String {
    if sections.is_empty() {
        return format!("<div class=\"mt-prose\">{content}</div>");
    }
    let (main, notes) = split_footnotes(content);
    let joined = format!("\n{main}");
    let mut parts = joined.split("\n<h2 ");
    let mut out = render_hero(parts.next().unwrap_or("").trim_start_matches('\n'));
    for (i, part) in parts.enumerate() {
        let s = sections.get(i);
        let raw_c = s.and_then(|x| x.component.as_deref());
        let cc = raw_c.map(|c| if c == "cards" { "features" } else { c });
        let body = match cc {
            Some("features") => strip_feature_separators(part),
            Some("faq") => transform_details(part, s.unwrap(), i + 1),
            Some(c) if is_extra_component(c) => transform_extra(c, part, s.unwrap(), i + 1),
            Some(c) if is_showcase_component(c) => transform_showcase(c, part, s.unwrap()),
            _ => part.to_owned(),
        };
        let mut cls = String::from("mt-section");
        if let Some(c) = cc {
            cls.push_str(&format!(" mt-c-{c}"));
        }
        if cc == Some("cta") && !body.contains("data-mt-result") {
            cls.push_str(" mt-cta");
        }
        if let Some(c) = s.and_then(|x| x.cols) {
            cls.push_str(&format!(" mt-cols-{c}"));
        }
        if cc == Some("features") && s.and_then(|x| x.badge.as_deref()) == Some("bottom") {
            cls.push_str(" mt-badge-bottom");
        }
        let name = s.and_then(|x| x.name.as_deref()).filter(|n| !n.is_empty());
        let sec_name = name.map_or_else(|| i.to_string(), escape_html);
        let dc = cc.map_or_else(String::new, |c| format!(" data-c=\"{}\"", escape_html(c)));
        out.push_str(&format!(
            "<section class=\"{cls}\" data-section=\"{sec_name}\"{dc}>\n<h2 {body}</section>"
        ));
    }
    if !notes.is_empty() {
        out.push_str(&format!("\n<div class=\"mt-endnotes\">{notes}</div>"));
    }
    out
}

/// Renders native `sections:` from raw YAML front matter, returning `None` if absent,
/// mismatched with top-level `<h2>` count, or using unsupported components.
pub fn render_from_front_matter(content: &str, yaml_header: &str) -> Option<String> {
    if !sections_are_native(yaml_header) {
        return None;
    }
    let specs = parse_sections_yaml(yaml_header)?;
    let supported = |s: &SectionSpec| s.component.as_deref().is_none_or(is_supported_component);
    let main = split_footnotes(content).0;
    let h2s = format!("\n{main}").matches("\n<h2 ").count();
    if !specs.iter().all(supported) || (!specs.is_empty() && h2s != specs.len()) {
        return None;
    }
    Some(render_sections(content, &specs))
}

fn split_footnotes(content: &str) -> (&str, &str) {
    content
        .find("\n<div class=\"footnotes\"")
        .map_or((content, ""), |i| (&content[..i], content[i..].trim()))
}

fn render_hero(raw: &str) -> String {
    let mut h = raw.to_owned();
    for (pat, rep) in [
        ("</h1>\n\n<p>", "</h1>\n\n<p class=\"mt-hero-lead\">"),
        ("</h1>\n<p>", "</h1>\n<p class=\"mt-hero-lead\">"),
    ] {
        if let Some(p) = h.find(pat) {
            h.replace_range(p..p + pat.len(), rep);
            break;
        }
    }
    let lead = h.contains("class=\"mt-hero-lead\"") || h.contains("class=\"mt-actions\"");
    format!(
        "<section class=\"mt-hero{}\">{h}</section>",
        if lead { "" } else { " mt-hero-plain" }
    )
}

fn strip_feature_separators(body: &str) -> String {
    let s = body
        .replace("</strong> — ", "</strong> ")
        .replace("</strong> – ", "</strong> ")
        .replace("</strong> - ", "</strong> ");
    if !s.contains("<li><strong>") {
        return s;
    }
    let mut parts = s.split("<li><strong>");
    let mut out = String::with_capacity(s.len());
    out.push_str(parts.next().unwrap_or(""));
    for seg in parts {
        out.push_str("<li><strong>");
        if let Some((tt, tail)) = seg.split_once("</strong>") {
            let trimmed = if tt.contains("<li") || tt.contains("</li>") {
                None
            } else {
                tail.strip_prefix(": ")
                    .or_else(|| tail.strip_prefix('：').map(str::trim_start))
            };
            if let Some(rest) = trimmed {
                out.push_str(&format!("{tt}</strong> {rest}"));
                continue;
            }
        }
        out.push_str(seg);
    }
    out
}
