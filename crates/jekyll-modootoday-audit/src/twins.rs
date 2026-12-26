use std::collections::HashSet;

use jekyll_modootoday_core::AuditFinding;

use crate::html::next_attr;
use crate::links::{is_external_or_special, normalize_target};

const TWIN_MARKER: &str = "type=\"text/markdown\"";

/// Verifies `<link rel="alternate" type="text/markdown" href="...">` points at an existing file.
pub fn check_twin_link(
    rel_path: &str,
    html: &str,
    known_files: &HashSet<String>,
) -> Vec<AuditFinding> {
    check_twin_link_with_baseurl(rel_path, html, known_files, "")
}

/// Verifies `<link rel="alternate" type="text/markdown" href="...">` after stripping `baseurl`.
pub fn check_twin_link_with_baseurl(
    rel_path: &str,
    html: &str,
    known_files: &HashSet<String>,
    baseurl: &str,
) -> Vec<AuditFinding> {
    let mut findings = Vec::new();
    let mut offset = 0;
    while let Some(rel_pos) = html[offset..].find(TWIN_MARKER) {
        let pos = offset + rel_pos;
        offset = pos + TWIN_MARKER.len();
        let Some(tag_start) = html[..pos].rfind('<') else {
            continue;
        };
        let Some(rel_end) = html[pos..].find('>') else {
            break;
        };
        let tag = &html[tag_start..pos + rel_end];
        let is_link = tag
            .get(..5)
            .is_some_and(|p| p.eq_ignore_ascii_case("<link"))
            && tag.as_bytes().get(5).is_some_and(u8::is_ascii_whitespace);
        if !is_link {
            continue;
        }
        if let Some((_, raw)) = next_attr(tag, "href=\"", &mut 0) {
            let raw = raw.trim();
            if raw.is_empty() || is_external_or_special(raw) {
                continue;
            }
            let decoded = normalize_target(raw, baseurl);
            let target = decoded.trim_start_matches('/');
            if !target.is_empty() && !known_files.contains(target) {
                findings.push(AuditFinding {
                    severity: "error".to_owned(),
                    rule: "missing_twin".to_owned(),
                    path: rel_path.to_owned(),
                    message: format!("missing markdown twin: /{target}"),
                });
            }
        }
    }
    findings
}
