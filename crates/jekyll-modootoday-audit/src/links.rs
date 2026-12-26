use std::collections::HashSet;

use jekyll_modootoday_core::AuditFinding;

pub use crate::extra::url::normalize_baseurl;
pub(crate) use crate::extra::url::{is_external_or_special, normalize_target, percent_decode};
use crate::html::{next_attr, strip_comments_and_raw, tag_name_before};

/// Extracts `id="..."` and non-`<meta>` `name="..."` anchors, skipping comments/script/style.
pub fn extract_ids(html: &str) -> HashSet<String> {
    let clean = strip_comments_and_raw(html, false);
    let mut ids = HashSet::new();
    for (attr, skip_meta) in [("id=\"", false), ("name=\"", true)] {
        let mut offset = 0;
        while let Some((pos, val)) = next_attr(&clean, attr, &mut offset) {
            let is_meta = skip_meta
                && tag_name_before(&clean[..pos]).is_some_and(|n| n.eq_ignore_ascii_case("meta"));
            if !val.is_empty() && !is_meta {
                ids.insert(val.to_owned());
            }
        }
    }
    ids
}

fn warn(rule: &str, path: &str, message: String) -> AuditFinding {
    AuditFinding {
        severity: "warning".to_owned(),
        rule: rule.to_owned(),
        path: path.to_owned(),
        message,
    }
}

fn url_exists(clean: &str, known_urls: &HashSet<String>) -> bool {
    clean.is_empty()
        || known_urls.contains(clean)
        || (!clean.ends_with('/') && known_urls.contains(&format!("{clean}/")))
}

/// Checks local `href="/..."`, `#fragment`, and `<img src>`/`<script src>` targets in O(1).
pub fn check_links(
    rel_path: &str,
    html: &str,
    known_urls: &HashSet<String>,
    ids: &HashSet<String>,
) -> Vec<AuditFinding> {
    check_links_with_baseurl(rel_path, html, known_urls, ids, "")
}

/// Checks local `href="/..."` (stripping `baseurl`), `#fragment`, and `img`/`script` `src`.
pub fn check_links_with_baseurl(
    rel_path: &str,
    html: &str,
    known_urls: &HashSet<String>,
    ids: &HashSet<String>,
    baseurl: &str,
) -> Vec<AuditFinding> {
    let clean_html = strip_comments_and_raw(html, true);
    let mut findings = Vec::new();
    let mut offset = 0;
    while let Some((_, raw)) = next_attr(&clean_html, "href=\"", &mut offset) {
        let href = raw.trim();
        if href.is_empty() || is_external_or_special(href) {
            continue;
        }
        if let Some(raw_frag) = href.strip_prefix('#') {
            let frag = percent_decode(raw_frag);
            if !frag.is_empty() && !frag.eq_ignore_ascii_case("top") && !ids.contains(frag.as_ref())
            {
                let msg = format!("missing fragment target #{frag}");
                findings.push(warn("missing_fragment", rel_path, msg));
            }
        } else if href.starts_with('/') {
            let clean = normalize_target(href, baseurl);
            if !url_exists(clean.as_ref(), known_urls) {
                let msg = format!("target not found: {clean}");
                findings.push(warn("broken_local_link", rel_path, msg));
            }
        }
    }
    let mut offset = 0;
    while let Some((pos, raw)) = next_attr(&clean_html, "src=\"", &mut offset) {
        let is_checked = tag_name_before(&clean_html[..pos])
            .is_some_and(|n| n.eq_ignore_ascii_case("img") || n.eq_ignore_ascii_case("script"));
        let src = raw.trim();
        if !is_checked || src.is_empty() || is_external_or_special(src) || !src.starts_with('/') {
            continue;
        }
        let clean = normalize_target(src, baseurl);
        if !url_exists(clean.as_ref(), known_urls) {
            let msg = format!("target not found: {clean}");
            findings.push(warn("broken_local_link", rel_path, msg));
        }
    }
    findings
}

/// Collects `(target_url, decoded_fragment)` pairs for cross-page `/other/#id` links.
pub fn collect_cross_page_fragments(html: &str, baseurl: &str) -> Vec<(String, String)> {
    let clean_html = strip_comments_and_raw(html, true);
    let mut out = Vec::new();
    let mut offset = 0;
    while let Some((_, raw)) = next_attr(&clean_html, "href=\"", &mut offset) {
        let href = raw.trim();
        if !href.starts_with('/') || is_external_or_special(href) {
            continue;
        }
        let Some((path_part, raw_frag)) = href.split_once('#') else {
            continue;
        };
        let frag = percent_decode(raw_frag);
        if frag.is_empty() || frag.eq_ignore_ascii_case("top") {
            continue;
        }
        let target = normalize_target(path_part, baseurl);
        if !target.is_empty() {
            out.push((target.into_owned(), frag.into_owned()));
        }
    }
    out
}
