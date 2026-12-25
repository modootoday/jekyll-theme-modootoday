use std::borrow::Cow;
use std::collections::HashSet;

use jekyll_modootoday_core::AuditFinding;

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

pub(crate) fn normalize_target<'a>(href: &'a str, baseurl: &str) -> Cow<'a, str> {
    let no_hash = href.split('#').next().unwrap_or(href);
    let clean = strip_baseurl(no_hash.split('?').next().unwrap_or(no_hash), baseurl);
    decode_percent_20(clean)
}

pub(crate) fn decode_percent_20(s: &str) -> Cow<'_, str> {
    if s.contains("%20") {
        Cow::Owned(s.replace("%20", " "))
    } else {
        Cow::Borrowed(s)
    }
}

/// Extracts `id="..."` and non-`<meta>` `name="..."` anchors without regex backtracking.
pub fn extract_ids(html: &str) -> HashSet<String> {
    let mut ids = HashSet::new();
    for (attr, skip_meta) in [("id=\"", false), ("name=\"", true)] {
        let mut offset = 0;
        while let Some((pos, val)) = next_attr(html, attr, &mut offset) {
            if !val.is_empty() && (!skip_meta || !in_meta_tag(&html[..pos])) {
                ids.insert(val.to_owned());
            }
        }
    }
    ids
}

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

fn in_meta_tag(before: &str) -> bool {
    let Some(tag) = before.rfind('<').map(|lt| &before[lt..]) else {
        return false;
    };
    !tag.contains('>')
        && tag
            .get(..5)
            .is_some_and(|p| p.eq_ignore_ascii_case("<meta"))
        && tag.as_bytes().get(5).is_some_and(u8::is_ascii_whitespace)
}

fn finding(rule: &str, path: &str, message: String) -> AuditFinding {
    AuditFinding {
        severity: "warning".to_owned(),
        rule: rule.to_owned(),
        path: path.to_owned(),
        message,
    }
}

/// Checks local `href="/..."` and `#fragment` targets against the site URL set.
pub fn check_links(
    rel_path: &str,
    html: &str,
    known_urls: &HashSet<String>,
    ids: &HashSet<String>,
) -> Vec<AuditFinding> {
    check_links_with_baseurl(rel_path, html, known_urls, ids, "")
}

/// Checks local `href="/..."` (stripping `baseurl`) and `#fragment` targets in O(1).
pub fn check_links_with_baseurl(
    rel_path: &str,
    html: &str,
    known_urls: &HashSet<String>,
    ids: &HashSet<String>,
    baseurl: &str,
) -> Vec<AuditFinding> {
    let mut findings = Vec::new();
    let mut offset = 0;
    while let Some((_, raw)) = next_attr(html, "href=\"", &mut offset) {
        let href = raw.trim();
        if href.is_empty() || is_external_or_special(href) {
            continue;
        }
        if let Some(raw_frag) = href.strip_prefix('#') {
            let frag = decode_percent_20(raw_frag);
            if !frag.is_empty() && !ids.contains(frag.as_ref()) {
                let msg = format!("missing fragment target #{frag}");
                findings.push(finding("missing_fragment", rel_path, msg));
            }
        } else if href.starts_with('/') {
            let clean = normalize_target(href, baseurl);
            let ok = clean.is_empty()
                || clean.starts_with("/assets/")
                || known_urls.contains(clean.as_ref())
                || (!clean.ends_with('/') && known_urls.contains(&format!("{clean}/")));
            if !ok {
                let msg = format!("target not found: {clean}");
                findings.push(finding("broken_local_link", rel_path, msg));
            }
        }
    }
    findings
}
