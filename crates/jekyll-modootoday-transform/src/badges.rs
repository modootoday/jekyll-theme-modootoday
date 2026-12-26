use std::collections::BTreeMap;

use jekyll_modootoday_core::escape_html;

const STATUS_VALUES: &[&str] = &["available", "partial", "planned"];
const CODE_OPENS: &[&str] = &[
    "<code class=\"language-plaintext highlighter-rouge\">",
    "<code>",
];

/// Converts `status:available|partial|planned` and `tag:<word>` code spans
/// into `span.mt-badge` markup matching `components.html`.
pub fn transform_badges(html: &str, labels: &BTreeMap<String, String>) -> String {
    let mut out = html.to_owned();
    if out.contains("status:") {
        for &val in STATUS_VALUES {
            let label = labels
                .get(&format!("status_{val}"))
                .or_else(|| labels.get(val))
                .map(|s| escape_html(s))
                .unwrap_or_else(|| capitalize(val));
            let replacement = format!(
                "<span class=\"mt-badge mt-badge-{val}\" data-variant=\"{val}\">{label}</span>"
            );
            for &open in CODE_OPENS {
                let needle = format!("{open}status:{val}</code>");
                if out.contains(&needle) {
                    out = out.replace(&needle, &replacement);
                }
            }
        }
    }
    if out.contains("tag:") {
        for &open in CODE_OPENS {
            let key = format!("{open}tag:");
            if out.contains(&key) {
                out = replace_tags(&out, &key);
            }
        }
    }
    out
}

fn replace_tags(html: &str, key: &str) -> String {
    let mut parts = html.split(key);
    let mut out = String::with_capacity(html.len());
    if let Some(first) = parts.next() {
        out.push_str(first);
    }
    for b in parts {
        let Some(end) = b.find("</code>") else {
            out.push_str(key);
            out.push_str(b);
            continue;
        };
        let val = &b[..end];
        if !is_valid_tag(val) {
            out.push_str(key);
            out.push_str(b);
            continue;
        }
        out.push_str(&format!(
            "<span class=\"mt-badge mt-badge-tag\" data-variant=\"tag\">{}</span>{}",
            escape_html(val),
            &b[end + 7..]
        ));
    }
    out
}

fn is_valid_tag(val: &str) -> bool {
    !val.is_empty()
        && val
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'.' | b'_' | b'-'))
}

fn capitalize(s: &str) -> String {
    let mut chars = s.chars();
    match chars.next() {
        Some(first) => format!("{}{}", first.to_ascii_uppercase(), chars.as_str()),
        None => String::new(),
    }
}
