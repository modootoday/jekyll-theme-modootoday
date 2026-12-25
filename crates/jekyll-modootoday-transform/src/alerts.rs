use std::collections::BTreeMap;

use jekyll_modootoday_core::escape_html;

const ALERT_TYPES: &[&str] = &["note", "tip", "important", "warning", "caution"];
const SEP_INDENTED: &str = "<blockquote>\n  <p>[!";
const SEP_COMPACT: &str = "<blockquote>\n<p>[!";

/// Converts GitHub-style alert blockquotes (`[!NOTE|TIP|IMPORTANT|WARNING|CAUTION]`,
/// case-insensitive) to `blockquote.mt-callout` matching `components.html`.
pub fn transform_alerts(
    html: &str,
    labels: &BTreeMap<String, String>,
    icons: &BTreeMap<String, String>,
) -> String {
    let sep = if html.contains(SEP_INDENTED) {
        SEP_INDENTED
    } else if html.contains(SEP_COMPACT) {
        SEP_COMPACT
    } else {
        return html.to_owned();
    };
    let mut out = html.to_owned();
    for marker_sep in [SEP_INDENTED, SEP_COMPACT] {
        if out.contains(marker_sep) {
            out = apply_sep(&out, marker_sep, labels, icons);
        }
    }
    let _ = sep;
    out
}

fn apply_sep(
    html: &str,
    sep: &str,
    labels: &BTreeMap<String, String>,
    icons: &BTreeMap<String, String>,
) -> String {
    let mut parts = html.split(sep);
    let mut out = String::with_capacity(html.len() + 64);
    if let Some(first) = parts.next() {
        out.push_str(first);
    }
    for ch in parts {
        let Some(bracket_end) = ch.find(']') else {
            out.push_str(sep);
            out.push_str(ch);
            continue;
        };
        let ty = ch[..bracket_end].to_ascii_lowercase();
        if !ALERT_TYPES.contains(&ty.as_str()) {
            out.push_str(sep);
            out.push_str(ch);
            continue;
        }
        let rest = &ch[bracket_end + 1..];
        let (l1, after) = match rest.find('\n') {
            Some(nl) => (rest[..nl].trim(), rest[nl + 1..].trim_start()),
            None => (rest.trim(), ""),
        };
        let body = if l1 == "</p>" {
            format!("\n  {after}")
        } else if l1 == "<br />" || l1 == "<br/>" || l1.is_empty() {
            format!("<p>{after}")
        } else {
            out.push_str(sep);
            out.push_str(ch);
            continue;
        };
        let title = labels
            .get(&format!("callout_{ty}"))
            .or_else(|| labels.get(&ty))
            .map(|s| escape_html(s))
            .unwrap_or_else(|| capitalize(&ty));
        let icon = icons.get(&ty).map(String::as_str).unwrap_or("");
        out.push_str(&format!(
            "<blockquote class=\"mt-callout mt-callout-{ty}\" data-variant=\"{ty}\" role=\"note\">\n  \
             <p class=\"mt-callout-title\">{icon}{title}</p>{body}"
        ));
    }
    out
}

fn capitalize(s: &str) -> String {
    let mut chars = s.chars();
    match chars.next() {
        Some(first) => format!("{}{}", first.to_ascii_uppercase(), chars.as_str()),
        None => String::new(),
    }
}
