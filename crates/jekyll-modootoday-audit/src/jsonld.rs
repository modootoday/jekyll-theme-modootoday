use std::collections::HashSet;

use jekyll_modootoday_core::AuditFinding;
use serde_json::Value;

use crate::html::{find_ci, find_tag_end, get_attr_any};

const URL_KEYS: &[&str] = &[
    "@id",
    "url",
    "item",
    "logo",
    "image",
    "sameAs",
    "contentUrl",
    "embedUrl",
    "urlTemplate",
    "applicationUrl",
    "downloadUrl",
    "installUrl",
];

fn finding(severity: &str, rule: &str, path: &str, message: String) -> AuditFinding {
    AuditFinding {
        severity: severity.to_owned(),
        rule: rule.to_owned(),
        path: path.to_owned(),
        message,
    }
}

fn is_schema_org(val: &str) -> bool {
    let t = val.trim().trim_end_matches('/');
    t.eq_ignore_ascii_case("https://schema.org") || t.eq_ignore_ascii_case("http://schema.org")
}

fn valid_context(ctx: &Value) -> bool {
    match ctx {
        Value::String(s) => is_schema_org(s),
        Value::Array(items) => items.iter().any(|v| v.as_str().is_some_and(is_schema_org)),
        _ => false,
    }
}

fn is_abs_http_url(s: &str) -> bool {
    s.get(..7)
        .is_some_and(|p| p.eq_ignore_ascii_case("http://"))
        || s.get(..8)
            .is_some_and(|p| p.eq_ignore_ascii_case("https://"))
}

fn check_urls(rel_path: &str, val: &Value, is_url_key: bool, out: &mut Vec<AuditFinding>) {
    match val {
        Value::String(s) if is_url_key && !is_abs_http_url(s) => {
            let msg = format!("JSON-LD URL is not absolute: {s}");
            out.push(finding("error", "jsonld_relative_url", rel_path, msg));
        }
        Value::Array(arr) => arr
            .iter()
            .for_each(|x| check_urls(rel_path, x, is_url_key, out)),
        Value::Object(map) => map
            .iter()
            .for_each(|(k, v)| check_urls(rel_path, v, URL_KEYS.contains(&k.as_str()), out)),
        _ => {}
    }
}

/// Validates inline JSON-LD `<script type="application/ld+json">` blocks (case/quote-tolerant).
pub fn check_jsonld(rel_path: &str, html: &str) -> Vec<AuditFinding> {
    let (mut findings, mut rest) = (Vec::new(), html);
    while let Some(lt) = rest.find('<') {
        let tail = &rest[lt..];
        if let Some(comment) = tail.strip_prefix("<!--") {
            let Some(end) = comment.find("-->") else {
                break;
            };
            rest = &comment[end + 3..];
            continue;
        }
        let is_script = tail
            .get(..7)
            .is_some_and(|p| p.eq_ignore_ascii_case("<script"))
            && tail.as_bytes().get(7).is_some_and(u8::is_ascii_whitespace);
        if !is_script {
            rest = &tail[1..];
            continue;
        }
        let Some(gt) = find_tag_end(tail) else { break };
        let after = &tail[gt + 1..];
        let is_ld = get_attr_any(&tail[..=gt], "type")
            .is_some_and(|v| v.eq_ignore_ascii_case("application/ld+json"));
        let Some(c) = find_ci(after, "</script") else {
            if is_ld {
                let msg = "unclosed JSON-LD script block".to_owned();
                findings.push(finding("error", "jsonld_unclosed", rel_path, msg));
            }
            break;
        };
        if is_ld {
            validate_payload(rel_path, after[..c].trim(), &mut findings);
        }
        let end_gt = after[c..]
            .find('>')
            .map(|e| c + e + 1)
            .unwrap_or(after.len());
        rest = &after[end_gt..];
    }
    findings
}

fn validate_payload(rel_path: &str, payload: &str, findings: &mut Vec<AuditFinding>) {
    let val = match serde_json::from_str::<Value>(payload) {
        Ok(v) => v,
        Err(err) => {
            let msg = format!("invalid JSON-LD: {err}");
            findings.push(finding("error", "jsonld_invalid", rel_path, msg));
            return;
        }
    };
    let Some(obj) = val.as_object() else { return };
    if !obj.contains_key("@context") || (!obj.contains_key("@type") && !obj.contains_key("@graph"))
    {
        let msg = "JSON-LD object missing @context or @type/@graph".to_owned();
        findings.push(finding("warning", "jsonld_missing_keys", rel_path, msg));
    }
    if obj.get("@context").is_some_and(|c| !valid_context(c)) {
        let msg = "JSON-LD @context is not https://schema.org".to_owned();
        findings.push(finding("error", "jsonld_invalid_context", rel_path, msg));
    }
    let mut seen_ids = HashSet::new();
    let nodes = obj.get("@graph").and_then(Value::as_array);
    for node in nodes.map_or(std::slice::from_ref(&val), Vec::as_slice) {
        if let Some(id) = node.get("@id").and_then(Value::as_str) {
            if !id.is_empty() && !seen_ids.insert(id) {
                let msg = format!("duplicate JSON-LD @id: {id}");
                findings.push(finding("error", "jsonld_duplicate_id", rel_path, msg));
            }
        }
    }
    check_urls(rel_path, &val, false, findings);
}
