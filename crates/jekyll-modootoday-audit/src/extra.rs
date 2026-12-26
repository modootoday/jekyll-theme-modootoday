use std::collections::HashSet;

use jekyll_modootoday_core::AuditFinding;

use crate::html::find_ci;

mod a11y;
pub(crate) mod collect;
mod llms;
pub(crate) mod url;

pub use a11y::check_a11y;
pub use llms::check_llms_budget;

fn finding(severity: &str, rule: &str, path: &str, message: String) -> AuditFinding {
    AuditFinding {
        severity: severity.to_owned(),
        rule: rule.to_owned(),
        path: path.to_owned(),
        message,
    }
}

fn strip_css_comments(css: &str) -> String {
    let mut out = String::with_capacity(css.len());
    let mut rest = css;
    while let Some(s) = rest.find("/*") {
        out.push_str(&rest[..s]);
        out.push(' ');
        match rest[s + 2..].find("*/") {
            Some(e) => rest = &rest[s + 2 + e + 2..],
            None => return out,
        }
    }
    out.push_str(rest);
    out
}

/// Collects `--mt-*` custom property definitions declared in a built CSS stylesheet.
pub fn collect_defined_css_vars(css: &str, out: &mut HashSet<String>) {
    let clean = strip_css_comments(css);
    let mut rest = clean.as_str();
    while let Some(pos) = rest.find("--mt-") {
        let prev = pos.checked_sub(1).map(|i| rest.as_bytes()[i]);
        let prev_ok = prev.is_none_or(|b| !b.is_ascii_alphanumeric() && b != b'-' && b != b'_');
        let after = &rest[pos..];
        let len = after
            .bytes()
            .take_while(|b| b.is_ascii_alphanumeric() || *b == b'-' || *b == b'_')
            .count();
        let ws = after[len..]
            .bytes()
            .take_while(u8::is_ascii_whitespace)
            .count();
        if prev_ok && len > 5 && after[len + ws..].starts_with(':') {
            out.insert(after[..len].to_owned());
        }
        rest = &after[len.max(1)..];
    }
}

/// Checks built CSS for undefined `var(--mt-*)`, leaked `@use`/`@forward`, and `@supports selector()`.
pub fn check_css(rel_path: &str, css: &str, defined_vars: &HashSet<String>) -> Vec<AuditFinding> {
    let clean = strip_css_comments(css);
    let mut findings = Vec::new();
    for line in clean.lines() {
        let t = line.trim_start();
        let sass_dir = [
            "@use ",
            "@use\"",
            "@use'",
            "@forward ",
            "@forward\"",
            "@forward'",
        ];
        if sass_dir.iter().any(|p| t.starts_with(p)) {
            let msg = "uncompiled Sass directive (@use/@forward) in built CSS".to_owned();
            findings.push(finding("error", "css_sass_leak", rel_path, msg));
        }
        if let Some(pos) = find_ci(t, "@supports") {
            let a = t[pos + 9..].trim_start();
            let a = a.strip_prefix("not").map(str::trim_start).unwrap_or(a);
            if a.get(..9)
                .is_some_and(|p| p.eq_ignore_ascii_case("selector("))
            {
                let msg = "@supports selector() leaked into built CSS".to_owned();
                findings.push(finding("error", "css_supports_selector", rel_path, msg));
            }
        }
    }
    let mut rest = clean.as_str();
    while let Some(pos) = find_ci(rest, "var(") {
        let after = &rest[pos + 4..];
        let Some(end) = after.find(')') else { break };
        let inner = after[..end].trim();
        if inner.starts_with("--mt-") && !inner.contains(',') && !defined_vars.contains(inner) {
            let msg = format!("undefined CSS custom property: {inner}");
            findings.push(finding("warning", "css_undefined_var", rel_path, msg));
        }
        rest = &after[end + 1..];
    }
    findings
}
