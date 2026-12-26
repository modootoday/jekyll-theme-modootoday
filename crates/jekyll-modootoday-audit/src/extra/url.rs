use std::borrow::Cow;

/// Normalizes a configured `baseurl` (e.g. `"/site/"` -> `"/site"`, `"/"` -> `""`).
pub fn normalize_baseurl(raw: &str) -> String {
    let t = raw.trim().trim_matches('/');
    if t.is_empty() {
        String::new()
    } else {
        format!("/{t}")
    }
}

/// Strips a normalized `baseurl` prefix on a path segment boundary.
pub(crate) fn strip_baseurl<'a>(path: &'a str, baseurl: &str) -> &'a str {
    let base = baseurl.trim().trim_end_matches('/');
    if base.is_empty() || path == base {
        return if base.is_empty() { path } else { "/" };
    }
    path.strip_prefix(base)
        .filter(|r| r.starts_with('/'))
        .unwrap_or(path)
}

pub(crate) fn is_external_or_special(href: &str) -> bool {
    let h = href.as_bytes();
    let has = |p: &[u8]| h.len() >= p.len() && h[..p.len()].eq_ignore_ascii_case(p);
    href.starts_with("//")
        || has(b"http://")
        || has(b"https://")
        || has(b"mailto:")
        || has(b"tel:")
        || has(b"javascript:")
        || has(b"data:")
}

fn hex_val(b: u8) -> Option<u8> {
    match b {
        b'0'..=b'9' => Some(b - b'0'),
        b'a'..=b'f' => Some(b - b'a' + 10),
        b'A'..=b'F' => Some(b - b'A' + 10),
        _ => None,
    }
}

/// Decodes `%XX` UTF-8 percent-encoding without allocating when no `%` is present.
pub(crate) fn percent_decode(s: &str) -> Cow<'_, str> {
    if !s.contains('%') {
        return Cow::Borrowed(s);
    }
    let b = s.as_bytes();
    let mut out = Vec::with_capacity(b.len());
    let mut i = 0;
    while i < b.len() {
        if b[i] == b'%' && i + 2 < b.len() {
            if let (Some(hi), Some(lo)) = (hex_val(b[i + 1]), hex_val(b[i + 2])) {
                out.push((hi << 4) | lo);
                i += 3;
                continue;
            }
        }
        out.push(b[i]);
        i += 1;
    }
    Cow::Owned(String::from_utf8_lossy(&out).into_owned())
}

pub(crate) fn normalize_target<'a>(href: &'a str, baseurl: &str) -> Cow<'a, str> {
    let no_hash = href.split('#').next().unwrap_or(href);
    let clean = strip_baseurl(no_hash.split('?').next().unwrap_or(no_hash), baseurl);
    percent_decode(clean)
}
