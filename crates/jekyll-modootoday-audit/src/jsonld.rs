use jekyll_modootoday_core::AuditFinding;
use serde_json::Value;

const MARKER: &str = "<script type=\"application/ld+json\">";

/// Validates every inline JSON-LD `<script type="application/ld+json">` block in `html`.
pub fn check_jsonld(rel_path: &str, html: &str) -> Vec<AuditFinding> {
    let mut findings = Vec::new();
    let mut rest = html;
    while let Some(start) = rest.find(MARKER) {
        let after = &rest[start + MARKER.len()..];
        let Some(end) = after.find("</script>") else {
            findings.push(AuditFinding {
                severity: "error".to_owned(),
                rule: "jsonld_unclosed".to_owned(),
                path: rel_path.to_owned(),
                message: "unclosed JSON-LD script block".to_owned(),
            });
            break;
        };
        let payload = after[..end].trim();
        match serde_json::from_str::<Value>(payload) {
            Ok(val) => {
                if let Some(obj) = val.as_object() {
                    if !obj.contains_key("@context")
                        || (!obj.contains_key("@type") && !obj.contains_key("@graph"))
                    {
                        findings.push(AuditFinding {
                            severity: "warning".to_owned(),
                            rule: "jsonld_missing_keys".to_owned(),
                            path: rel_path.to_owned(),
                            message: "JSON-LD object missing @context or @type/@graph".to_owned(),
                        });
                    }
                }
            }
            Err(err) => findings.push(AuditFinding {
                severity: "error".to_owned(),
                rule: "jsonld_invalid".to_owned(),
                path: rel_path.to_owned(),
                message: format!("invalid JSON-LD: {err}"),
            }),
        }
        rest = &after[end + 9..];
    }
    findings
}
