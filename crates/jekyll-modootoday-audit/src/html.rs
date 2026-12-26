use std::borrow::Cow;

/// Finds `needle` (ASCII) case-insensitively in `haystack`, returning the byte offset.
pub(crate) fn find_ci(haystack: &str, needle: &str) -> Option<usize> {
    let nb = needle.as_bytes();
    if nb.is_empty() || nb.len() > haystack.len() {
        return None;
    }
    let hb = haystack.as_bytes();
    (0..=hb.len() - nb.len()).find(|&i| hb[i..i + nb.len()].eq_ignore_ascii_case(nb))
}

/// Finds the closing `>` of an opening HTML tag, skipping quoted attribute values.
pub(crate) fn find_tag_end(s: &str) -> Option<usize> {
    let (b, mut i, mut quote) = (s.as_bytes(), 0, None);
    while i < b.len() {
        match (quote, b[i]) {
            (Some(q), ch) if ch == q => quote = None,
            (None, ch @ (b'"' | b'\'')) => quote = Some(ch),
            (None, b'>') => return Some(i),
            _ => {}
        }
        i += 1;
    }
    None
}

fn tag_boundary(s: &str, len: usize) -> bool {
    s.as_bytes()
        .get(len)
        .is_some_and(|&c| c.is_ascii_whitespace() || c == b'>' || c == b'/')
}

fn skip_raw_elem<'a>(body: &'a str, close_tag: &str) -> Option<&'a str> {
    let c = find_ci(body, close_tag)?;
    let ce = body[c..].find('>')?;
    Some(&body[c + ce + 1..])
}

/// Strips HTML comments and `<script>`/`<style>` content so scans avoid false positives.
pub(crate) fn strip_comments_and_raw(html: &str, keep_script_open: bool) -> Cow<'_, str> {
    if !html.contains("<!--")
        && find_ci(html, "<script").is_none()
        && find_ci(html, "<style").is_none()
    {
        return Cow::Borrowed(html);
    }
    let (mut out, mut rest) = (String::with_capacity(html.len()), html);
    while let Some(lt) = rest.find('<') {
        out.push_str(&rest[..lt]);
        let tail = &rest[lt..];
        if let Some(comment) = tail.strip_prefix("<!--") {
            let Some(end) = comment.find("-->") else {
                break;
            };
            rest = &comment[end + 3..];
        } else if tail
            .get(..7)
            .is_some_and(|p| p.eq_ignore_ascii_case("<script"))
            && tag_boundary(tail, 7)
        {
            let Some(gt) = find_tag_end(tail) else { break };
            if keep_script_open {
                out.push_str(&tail[..=gt]);
            }
            let Some(next) = skip_raw_elem(&tail[gt + 1..], "</script") else {
                break;
            };
            rest = next;
        } else if tail
            .get(..6)
            .is_some_and(|p| p.eq_ignore_ascii_case("<style"))
            && tag_boundary(tail, 6)
        {
            let Some(gt) = find_tag_end(tail) else { break };
            let Some(next) = skip_raw_elem(&tail[gt + 1..], "</style") else {
                break;
            };
            rest = next;
        } else {
            out.push('<');
            rest = &tail[1..];
        }
    }
    out.push_str(rest);
    Cow::Owned(out)
}

/// Finds the next double-quoted attribute value preceded by ASCII whitespace.
pub(crate) fn next_attr<'a>(
    html: &'a str,
    attr: &str,
    offset: &mut usize,
) -> Option<(usize, &'a str)> {
    while let Some(rel_pos) = html[*offset..].find(attr) {
        let pos = *offset + rel_pos;
        let prev_is_ws = pos > 0 && html.as_bytes()[pos - 1].is_ascii_whitespace();
        let after = &html[pos + attr.len()..];
        let end = after.find('"')?;
        *offset = pos + attr.len() + end + 1;
        if prev_is_ws {
            return Some((pos, &after[..end]));
        }
    }
    None
}

/// Reads an HTML attribute value (double-, single-, or unquoted) case-insensitively inside a tag.
pub(crate) fn get_attr_any<'a>(tag: &'a str, name: &str) -> Option<&'a str> {
    let (b, nb, mut i) = (tag.as_bytes(), name.as_bytes(), 0);
    while i + nb.len() <= b.len() {
        if i > 0 && b[i - 1].is_ascii_whitespace() && b[i..i + nb.len()].eq_ignore_ascii_case(nb) {
            let mut j = i + nb.len();
            while j < b.len() && b[j].is_ascii_whitespace() {
                j += 1;
            }
            if b.get(j) != Some(&b'=') {
                return Some("");
            }
            j += 1;
            while j < b.len() && b[j].is_ascii_whitespace() {
                j += 1;
            }
            let rest = tag.get(j..)?;
            if let Some(q @ (b'"' | b'\'')) = b.get(j).copied() {
                return Some(rest[1..rest[1..].find(q as char)? + 1].trim());
            }
            let end = rest
                .find(|c: char| c.is_ascii_whitespace() || c == '>')
                .unwrap_or(rest.len());
            return Some(rest[..end].trim_end_matches('/').trim());
        }
        i += 1;
    }
    None
}

/// Returns the opening tag name (without `<`) when `before` ends inside an unclosed `<tag ...`.
pub(crate) fn tag_name_before(before: &str) -> Option<&str> {
    let tag = &before[before.rfind('<')? + 1..];
    if tag.contains('>') {
        return None;
    }
    let end = tag
        .find(|c: char| c.is_ascii_whitespace() || c == '/')
        .unwrap_or(tag.len());
    (!tag[..end].is_empty()).then_some(&tag[..end])
}
