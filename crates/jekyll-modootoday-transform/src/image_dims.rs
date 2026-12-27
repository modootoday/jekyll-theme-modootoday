use std::collections::BTreeMap;

const MARKER: &str = "<img ";

/// Injects `width="W" height="H" decoding="async"` onto `<img>` tags matching `image_dims`.
///
/// No-op when `image_dims` is empty. Skips tags with `width=` or `height=`,
/// strips `?query`, `#hash`, and matching `baseurl` prefix before lookup.
pub fn transform_image_dims(
    html: &str,
    image_dims: &BTreeMap<String, [u32; 2]>,
    baseurl: &str,
) -> String {
    if image_dims.is_empty() || !html.contains(MARKER) {
        return html.to_owned();
    }
    let base = baseurl.trim_end_matches('/');
    let mut parts = html.split(MARKER);
    let mut out = String::with_capacity(html.len() + 64);
    if let Some(first) = parts.next() {
        out.push_str(first);
    }
    for chunk in parts {
        let Some(end) = chunk.find('>') else {
            out.push_str(MARKER);
            out.push_str(chunk);
            continue;
        };
        let (tag, rest) = (&chunk[..end], &chunk[end..]);
        let skip = has_attr(tag, "width") || has_attr(tag, "height");
        let dims = if skip {
            None
        } else {
            attr_value(tag, "src")
                .and_then(|src| image_dims.get(normalize_key(src, base)))
                .filter(|[w, h]| *w > 0 && *h > 0)
        };
        let Some(&[w, h]) = dims else {
            out.push_str(MARKER);
            out.push_str(chunk);
            continue;
        };
        let dec = if has_attr(tag, "decoding") {
            ""
        } else {
            " decoding=\"async\""
        };
        out.push_str(&format!(
            "<img width=\"{w}\" height=\"{h}\"{dec} {tag}{rest}"
        ));
    }
    out
}

fn normalize_key<'a>(src: &'a str, base: &str) -> &'a str {
    let no_q = src.split('?').next().unwrap_or(src);
    let clean = no_q.split('#').next().unwrap_or(no_q);
    if !base.is_empty()
        && clean.starts_with(base)
        && clean.as_bytes().get(base.len()) == Some(&b'/')
    {
        &clean[base.len()..]
    } else {
        clean
    }
}

fn find_attr_val<'a>(tag: &'a str, name: &str) -> Option<&'a str> {
    let lower = tag.to_ascii_lowercase();
    let needle = format!("{name}=");
    let mut from = 0;
    while let Some(rel) = lower[from..].find(&needle) {
        let idx = from + rel;
        if idx == 0 || lower.as_bytes()[idx - 1].is_ascii_whitespace() {
            return Some(&tag[idx + needle.len()..]);
        }
        from = idx + needle.len();
    }
    None
}

fn has_attr(tag: &str, name: &str) -> bool {
    find_attr_val(tag, name).is_some()
}

fn attr_value<'a>(tag: &'a str, name: &str) -> Option<&'a str> {
    let rest = find_attr_val(tag, name)?;
    let quote = *rest.as_bytes().first()?;
    if quote == b'"' || quote == b'\'' {
        let inner = &rest[1..];
        return inner.find(quote as char).map(|end| &inner[..end]);
    }
    None
}
