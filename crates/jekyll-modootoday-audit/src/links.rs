use std::collections::HashSet;

use jekyll_modootoday_core::AuditFinding;

/// Extracts `id="..."` attributes from HTML without regex backtracking.
pub fn extract_ids(html: &str) -> HashSet<String> {
    let mut ids = HashSet::new();
    let mut rest = html;
    while let Some(pos) = rest.find(" id=\"") {
        let after = &rest[pos + 5..];
        let Some(end) = after.find('"') else { break };
        if !after[..end].is_empty() {
            ids.insert(after[..end].to_owned());
        }
        rest = &after[end + 1..];
    }
    ids
}

/// Checks local `href="/..."` and `#fragment` targets against the site URL set.
pub fn check_links(
    rel_path: &str,
    html: &str,
    known_urls: &HashSet<String>,
    ids: &HashSet<String>,
) -> Vec<AuditFinding> {
    let mut findings = Vec::new();
    let mut rest = html;
    while let Some(pos) = rest.find("href=\"") {
        let after = &rest[pos + 6..];
        let Some(end) = after.find('"') else { break };
        let href = &after[..end];
        if let Some(frag) = href.strip_prefix('#') {
            if !frag.is_empty() && !ids.contains(frag) {
                findings.push(AuditFinding {
                    severity: "warning".to_owned(),
                    rule: "missing_fragment".to_owned(),
                    path: rel_path.to_owned(),
                    message: format!("missing fragment target #{frag}"),
                });
            }
        } else if href.starts_with('/') && !href.starts_with("//") {
            let clean = href
                .split('#')
                .next()
                .unwrap_or(href)
                .split('?')
                .next()
                .unwrap_or(href);
            if !clean.is_empty() && !clean.starts_with("/assets/") && !known_urls.contains(clean) {
                let with_slash = format!("{clean}/");
                if !known_urls.contains(&with_slash) {
                    findings.push(AuditFinding {
                        severity: "warning".to_owned(),
                        rule: "broken_local_link".to_owned(),
                        path: rel_path.to_owned(),
                        message: format!("target not found: {clean}"),
                    });
                }
            }
        }
        rest = &after[end + 1..];
    }
    findings
}
