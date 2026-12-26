use jekyll_modootoday_core::{AuditReport, ENGINE_VERSION};

/// Renders a valid SARIF 2.1.0 document from an [`AuditReport`].
pub(crate) fn render_sarif_basic(r: &AuditReport) -> String {
    let results: Vec<serde_json::Value> = r
        .findings
        .iter()
        .map(|i| {
            let lvl = if i.severity == "error" {
                "error"
            } else {
                "warning"
            };
            serde_json::json!({
                "ruleId": i.rule,
                "level": lvl,
                "message": { "text": i.message },
                "locations": [{ "physicalLocation": { "artifactLocation": { "uri": i.path } } }]
            })
        })
        .collect();
    serde_json::to_string(&serde_json::json!({
        "version": "2.1.0",
        "$schema": "https://json.schemastore.org/sarif-2.1.0.json",
        "runs": [{
            "tool": { "driver": { "name": "jekyll-modootoday", "version": ENGINE_VERSION } },
            "results": results
        }]
    }))
    .unwrap_or_else(|_| "{}".to_owned())
}
