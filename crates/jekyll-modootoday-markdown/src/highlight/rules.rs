use jekyll_modootoday_core::escape_html;

use super::langs::{LangSpec, Mode};
use super::push_span;

pub(crate) fn highlight_with_spec(body: &str, spec: &LangSpec) -> String {
    let bytes = body.as_bytes();
    let mut out = String::with_capacity(body.len().saturating_mul(2));
    let mut i = 0;
    while i < bytes.len() {
        let rest = &body[i..];
        if let Some((open, close)) = spec.block_comment {
            if let Some(after) = rest.strip_prefix(open) {
                let end = after
                    .find(close)
                    .map_or(rest.len(), |e| open.len() + e + close.len());
                push_span(&mut out, "c", &rest[..end]);
                i += end;
                continue;
            }
        }
        if spec.line_comments.iter().any(|p| rest.starts_with(p)) {
            let end = rest.find('\n').unwrap_or(rest.len());
            push_span(&mut out, "c", &rest[..end]);
            i += end;
            continue;
        }
        let b = bytes[i];
        if spec.strings.contains(&b) {
            let end = scan_string(bytes, i, b);
            let json_key = matches!(spec.mode, Mode::Json) && next_non_ws(bytes, end) == Some(b':');
            push_span(&mut out, if json_key { "na" } else { "s" }, &body[i..end]);
            i = end;
        } else if b.is_ascii_digit() {
            let end = scan_while(bytes, i, |c| c.is_ascii_alphanumeric() || c == b'_');
            push_span(&mut out, "mi", &body[i..end]);
            i = end;
        } else if b.is_ascii_alphabetic()
            || b == b'_'
            || (matches!(spec.mode, Mode::Css) && b == b'@')
        {
            let dash = matches!(spec.mode, Mode::Css | Mode::Yaml | Mode::Config);
            let end = scan_while(bytes, i, |c| {
                c.is_ascii_alphanumeric() || c == b'_' || (dash && c == b'-')
            });
            let word = &body[i..end];
            match classify_ident(word, bytes, end, spec) {
                Some(c) => push_span(&mut out, c, word),
                None => out.push_str(&escape_html(word)),
            }
            i = end;
        } else if matches!(
            b,
            b'(' | b')' | b'[' | b']' | b'{' | b'}' | b',' | b';' | b'.'
        ) {
            push_span(&mut out, "p", &body[i..i + 1]);
            i += 1;
        } else if is_operator(b) {
            push_span(&mut out, "o", &body[i..i + 1]);
            i += 1;
        } else if b.is_ascii_whitespace() {
            out.push(b as char);
            i += 1;
        } else {
            let ch = rest.chars().next().unwrap();
            out.push_str(&escape_html(&rest[..ch.len_utf8()]));
            i += ch.len_utf8();
        }
    }
    out
}

fn is_operator(b: u8) -> bool {
    b"+-*/=!<>|&^~%?:".contains(&b)
}

fn classify_ident(word: &str, bytes: &[u8], end: usize, spec: &LangSpec) -> Option<&'static str> {
    let has = |list: &str| {
        !list.is_empty()
            && list.split(' ').any(|k| {
                if spec.case_insensitive {
                    word.eq_ignore_ascii_case(k)
                } else {
                    word == k
                }
            })
    };
    if has(spec.keywords) {
        return Some("k");
    }
    if has(spec.builtins) {
        return Some("nb");
    }
    let after_colon = bytes.get(end) == Some(&b':')
        && matches!(bytes.get(end + 1), None | Some(b' ' | b'\n' | b'\r'));
    if matches!(spec.mode, Mode::Yaml) && after_colon {
        return Some("na");
    }
    if matches!(spec.mode, Mode::Config) && next_non_ws(bytes, end) == Some(b'=') {
        return Some("na");
    }
    if matches!(spec.mode, Mode::Css) && next_non_ws(bytes, end) == Some(b':') {
        return Some("na");
    }
    if matches!(spec.mode, Mode::Code) && bytes.get(end) == Some(&b'(') {
        return Some("nf");
    }
    None
}

pub(crate) fn scan_string(bytes: &[u8], start: usize, quote: u8) -> usize {
    let mut i = start + 1;
    while i < bytes.len() {
        if bytes[i] == b'\\' && i + 1 < bytes.len() {
            i += 2;
            continue;
        }
        i += 1;
        if bytes[i - 1] == quote {
            break;
        }
    }
    i
}

pub(crate) fn scan_while(bytes: &[u8], start: usize, pred: impl Fn(u8) -> bool) -> usize {
    let mut i = start + 1;
    while i < bytes.len() && pred(bytes[i]) {
        i += 1;
    }
    i
}

fn next_non_ws(bytes: &[u8], mut i: usize) -> Option<u8> {
    while i < bytes.len() && matches!(bytes[i], b' ' | b'\t') {
        i += 1;
    }
    bytes.get(i).copied()
}
