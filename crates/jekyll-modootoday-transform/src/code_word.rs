//! Linear, tag-safe, entity-safe HTML helpers for `[!code title:...]` and `[!code word:...]`.
//! Zero regex, zero ReDoS, `#![forbid(unsafe_code)]`.

/// Escapes raw HTML special characters while preserving already-valid HTML entities.
pub fn escape_once(input: &str) -> String {
    let bytes = input.as_bytes();
    let mut out = String::with_capacity(input.len());
    let mut i = 0;
    while i < bytes.len() {
        match bytes[i] {
            b'<' | b'>' | b'"' | b'\'' => {
                out.push_str(match bytes[i] {
                    b'<' => "&lt;",
                    b'>' => "&gt;",
                    b'"' => "&quot;",
                    _ => "&#39;",
                });
                i += 1;
            }
            b'&' => match entity_len_at(&input[i..]) {
                Some(elen) => {
                    out.push_str(&input[i..i + elen]);
                    i += elen;
                }
                None => {
                    out.push_str("&amp;");
                    i += 1;
                }
            },
            _ => {
                let ch = input[i..].chars().next().unwrap();
                out.push(ch);
                i += ch.len_utf8();
            }
        }
    }
    out
}

/// Wraps literal occurrences of `words` (sorted longest-first) in `<mark class="mt-cw">...</mark>`
/// inside text nodes only, skipping HTML tags and never splitting HTML entities.
pub fn highlight_words(html: &str, words: &[String]) -> String {
    if words.is_empty() || html.is_empty() {
        return html.to_owned();
    }
    let mut out = String::with_capacity(html.len() + 32);
    let mut rest = html;
    while let Some(lt) = rest.find('<') {
        if lt > 0 {
            highlight_text(&rest[..lt], words, &mut out);
        }
        let after_lt = &rest[lt..];
        let Some(gt) = after_lt.find('>') else {
            out.push_str(after_lt);
            return out;
        };
        out.push_str(&after_lt[..gt + 1]);
        rest = &after_lt[gt + 1..];
    }
    if !rest.is_empty() {
        highlight_text(rest, words, &mut out);
    }
    out
}

fn highlight_text(text: &str, words: &[String], out: &mut String) {
    let mut i = 0;
    while i < text.len() {
        let slice = &text[i..];
        if let Some(w) = words
            .iter()
            .find(|w| slice.starts_with(w.as_str()) && !splits_entity(text, i, i + w.len()))
        {
            out.push_str("<mark class=\"mt-cw\">");
            out.push_str(w);
            out.push_str("</mark>");
            i += w.len();
            continue;
        }
        if slice.as_bytes()[0] == b'&' {
            if let Some(elen) = entity_len_at(slice) {
                out.push_str(&slice[..elen]);
                i += elen;
                continue;
            }
        }
        let ch = slice.chars().next().unwrap();
        out.push(ch);
        i += ch.len_utf8();
    }
}

fn splits_entity(text: &str, start: usize, end: usize) -> bool {
    let matched = &text[start..end];
    let Some(amp_rel) = matched.rfind('&') else {
        return false;
    };
    if matched[amp_rel..].contains(';') {
        return false;
    }
    let amp = start + amp_rel;
    entity_len_at(&text[amp..]).is_some_and(|elen| amp + elen > end)
}

pub(crate) fn entity_len_at(s: &str) -> Option<usize> {
    if !s.starts_with('&') {
        return None;
    }
    let limit = s.len().min(12);
    let semi = s.as_bytes()[..limit].iter().position(|&b| b == b';')?;
    let inner = &s[1..semi];
    if inner.is_empty() {
        return None;
    }
    let valid = if let Some(hex) = inner
        .strip_prefix("#x")
        .or_else(|| inner.strip_prefix("#X"))
    {
        !hex.is_empty() && hex.bytes().all(|b| b.is_ascii_hexdigit())
    } else if let Some(dec) = inner.strip_prefix('#') {
        !dec.is_empty() && dec.bytes().all(|b| b.is_ascii_digit())
    } else {
        inner.as_bytes()[0].is_ascii_alphabetic()
            && inner.bytes().all(|b| b.is_ascii_alphanumeric())
    };
    valid.then_some(semi + 1)
}
