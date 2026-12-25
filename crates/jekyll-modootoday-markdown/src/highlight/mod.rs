//! Pure-safe Rouge-compatible syntax highlighter emitting CSS class spans only.

mod diff;
mod langs;
mod langs_extra;
mod rules;

use jekyll_modootoday_core::escape_html;

/// Blocks larger than this byte limit fall back to escaped plaintext.
pub const MAX_HIGHLIGHT_BYTES: usize = 128 * 1024;

/// Highlights `body` for `lang` into Rouge-compatible HTML spans with zero inline styles.
pub fn highlight_code(lang: &str, body: &str) -> String {
    if body.is_empty() || body.len() > MAX_HIGHLIGHT_BYTES {
        return escape_html(body);
    }
    let norm = lang.trim().to_ascii_lowercase();
    if matches!(norm.as_str(), "diff" | "patch") {
        return diff::highlight_diff(body);
    }
    match langs::find_spec(&norm) {
        Some(spec) if matches!(spec.mode, langs::Mode::Markup) => highlight_markup(body),
        Some(spec) => rules::highlight_with_spec(body, spec),
        None => escape_html(body),
    }
}

pub(crate) fn push_span(out: &mut String, cls: &str, text: &str) {
    if text.is_empty() {
        return;
    }
    out.push_str("<span class=\"");
    out.push_str(cls);
    out.push_str("\">");
    out.push_str(&escape_html(text));
    out.push_str("</span>");
}

fn highlight_markup(body: &str) -> String {
    let mut out = String::with_capacity(body.len().saturating_mul(2));
    let mut i = 0;
    while i < body.len() {
        let rest = &body[i..];
        let end = if let Some(after) = rest.strip_prefix("<!--") {
            let e = after.find("-->").map_or(rest.len(), |x| 4 + x + 3);
            push_span(&mut out, "c", &rest[..e]);
            e
        } else if rest.starts_with('<') {
            let e = rest.find('>').map_or(rest.len(), |x| x + 1);
            emit_tag(&mut out, &rest[..e]);
            e
        } else {
            let e = rest.find('<').unwrap_or(rest.len());
            out.push_str(&escape_html(&rest[..e]));
            e
        };
        i += end;
    }
    out
}

fn emit_tag(out: &mut String, tag: &str) {
    let (bytes, mut i, mut saw_name) = (tag.as_bytes(), 0, false);
    while i < bytes.len() {
        let b = bytes[i];
        if matches!(b, b'<' | b'>' | b'/' | b'!') {
            push_span(out, "nt", &tag[i..i + 1]);
            i += 1;
        } else if b == b'=' {
            push_span(out, "o", "=");
            i += 1;
        } else if b == b'"' || b == b'\'' {
            let end = rules::scan_string(bytes, i, b);
            push_span(out, "s", &tag[i..end]);
            i = end;
        } else if b.is_ascii_alphabetic() || b == b'_' {
            let end = rules::scan_while(bytes, i, |c| {
                c.is_ascii_alphanumeric() || matches!(c, b'_' | b'-' | b':')
            });
            push_span(out, if !saw_name { "nt" } else { "na" }, &tag[i..end]);
            saw_name = true;
            i = end;
        } else {
            let ch = tag[i..].chars().next().unwrap();
            out.push_str(&escape_html(&tag[i..i + ch.len_utf8()]));
            i += ch.len_utf8();
        }
    }
}
