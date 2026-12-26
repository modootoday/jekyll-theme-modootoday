use std::collections::HashSet;

use jekyll_modootoday_core::AuditFinding;

use crate::html::{find_tag_end, get_attr_any, next_attr, strip_comments_and_raw};

fn warn(rule: &str, path: &str, message: String) -> AuditFinding {
    AuditFinding {
        severity: "warning".to_owned(),
        rule: rule.to_owned(),
        path: path.to_owned(),
        message,
    }
}

/// Runs basic HTML accessibility checks: missing `alt`, duplicate `id`, multiple `<h1>`, `doc-endnote`.
pub fn check_a11y(rel_path: &str, html: &str) -> Vec<AuditFinding> {
    let clean = strip_comments_and_raw(html, false);
    let mut findings = Vec::new();
    let mut h1_count = 0usize;
    let mut rest = clean.as_ref();
    while let Some(lt) = rest.find('<') {
        let tail = &rest[lt..];
        let Some(gt) = find_tag_end(tail) else { break };
        let tag = &tail[..=gt];
        let b4 = tag.as_bytes().get(4).copied().unwrap_or(0);
        let b3 = tag.as_bytes().get(3).copied().unwrap_or(0);
        if tag.get(..4).is_some_and(|p| p.eq_ignore_ascii_case("<img"))
            && (b4.is_ascii_whitespace() || b4 == b'>' || b4 == b'/')
            && get_attr_any(tag, "alt").is_none()
        {
            let msg = "<img> missing alt attribute".to_owned();
            findings.push(warn("a11y_img_missing_alt", rel_path, msg));
        } else if tag.get(..3).is_some_and(|p| p.eq_ignore_ascii_case("<h1"))
            && (b3.is_ascii_whitespace() || b3 == b'>')
        {
            h1_count += 1;
        }
        if get_attr_any(tag, "role").is_some_and(|r| r.eq_ignore_ascii_case("doc-endnote")) {
            let msg = "deprecated ARIA role=\"doc-endnote\"".to_owned();
            findings.push(warn("a11y_deprecated_role", rel_path, msg));
        }
        rest = &tail[gt + 1..];
    }
    if h1_count > 1 {
        let msg = format!("page has {h1_count} <h1> elements");
        findings.push(warn("a11y_multiple_h1", rel_path, msg));
    }
    let (mut seen, mut duped, mut offset) = (HashSet::new(), HashSet::new(), 0);
    while let Some((_, val)) = next_attr(&clean, "id=\"", &mut offset) {
        if !val.is_empty() && !seen.insert(val) && duped.insert(val) {
            let msg = format!("duplicate id attribute: {val}");
            findings.push(warn("a11y_duplicate_id", rel_path, msg));
        }
    }
    findings
}
