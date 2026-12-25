use std::collections::HashSet;

use jekyll_modootoday_core::AuditFinding;

/// Verifies `<link rel="alternate" type="text/markdown" href="...">` points at an existing file.
pub fn check_twin_link(
    rel_path: &str,
    html: &str,
    known_files: &HashSet<String>,
) -> Vec<AuditFinding> {
    let mut findings = Vec::new();
    if let Some(pos) = html.find("type=\"text/markdown\"") {
        let window_start = pos.saturating_sub(120);
        let window_end = (pos + 200).min(html.len());
        let slice = &html[window_start..window_end];
        if let Some(hp) = slice.find("href=\"") {
            let after = &slice[hp + 6..];
            if let Some(end) = after.find('"') {
                let target = after[..end].trim_start_matches('/');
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
    }
    findings
}
