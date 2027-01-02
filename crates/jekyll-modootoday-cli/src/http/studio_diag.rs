use std::fs;
use std::path::Path;
use std::sync::atomic::AtomicU64;
use std::sync::RwLock;

use jekyll_modootoday_audit::{audit_site_with_config, render_sarif, AuditConfig};

use super::studio_lint::walk_source_lints;

/// Shared state for `--studio`, decoupling Studio SSE generation from preview reload.
pub(crate) struct StudioState {
    pub snap: RwLock<StudioSnapshot>,
    pub gen: AtomicU64,
}

impl StudioState {
    pub(crate) fn new(initial: StudioSnapshot) -> Self {
        Self {
            snap: RwLock::new(initial),
            gen: AtomicU64::new(1),
        }
    }
}

/// Single normalized diagnostic exposed over `/__mt_studio/diagnostics.json`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct StudioDiagnostic {
    pub rule: String,
    pub severity: String,
    pub file: String,
    pub line: usize,
    pub message: String,
    pub source: String,
}

/// Immutable snapshot shared between the watcher thread and loopback HTTP handlers.
#[derive(Debug, Clone)]
pub(crate) struct StudioSnapshot {
    pub generation: u64,
    pub build_ok: bool,
    pub build_error: Option<String>,
    pub audit_errors: usize,
    pub audit_warnings: usize,
    pub diagnostics: Vec<StudioDiagnostic>,
    pub sarif: String,
}

impl StudioSnapshot {
    pub(crate) fn to_json_vec(&self) -> Vec<u8> {
        let diags: Vec<serde_json::Value> = self
            .diagnostics
            .iter()
            .map(|d| {
                serde_json::json!({
                    "rule": d.rule,
                    "severity": d.severity,
                    "file": d.file,
                    "line": d.line,
                    "message": d.message,
                    "source": d.source,
                })
            })
            .collect();
        let val = serde_json::json!({
            "generation": self.generation,
            "build_ok": self.build_ok,
            "build_error": self.build_error,
            "audit_errors": self.audit_errors,
            "audit_warnings": self.audit_warnings,
            "diagnostics": diags,
        });
        serde_json::to_vec(&val).unwrap_or_else(|_| b"{}".to_vec())
    }
}

/// Collects site audit findings, SARIF 2.1.0 output, and `md-components v1` source lints.
pub(crate) fn collect_studio_snapshot(
    src: &Path,
    dst: &Path,
    baseurl: &str,
    generation: u64,
    build_error: Option<String>,
) -> StudioSnapshot {
    let mut diagnostics = Vec::new();
    let build_ok = build_error.is_none();
    if let Some(ref err) = build_error {
        diagnostics.push(StudioDiagnostic {
            rule: "build/error".to_owned(),
            severity: "error".to_owned(),
            file: String::new(),
            line: 1,
            message: err.clone(),
            source: "build".to_owned(),
        });
    }
    let (audit_errors, audit_warnings, sarif) = match audit_site_with_config(&AuditConfig {
        site_dir: dst.to_string_lossy().into_owned(),
        baseurl: baseurl.to_owned(),
    }) {
        Ok(report) => {
            for f in &report.findings {
                diagnostics.push(StudioDiagnostic {
                    rule: f.rule.clone(),
                    severity: f.severity.clone(),
                    file: f.path.clone(),
                    line: 1,
                    message: f.message.clone(),
                    source: "audit".to_owned(),
                });
            }
            (report.errors, report.warnings, render_sarif(&report))
        }
        Err(e) => {
            diagnostics.push(StudioDiagnostic {
                rule: "audit/error".to_owned(),
                severity: "error".to_owned(),
                file: String::new(),
                line: 1,
                message: e.to_string(),
                source: "audit".to_owned(),
            });
            (1, 0, r#"{"version":"2.1.0","runs":[]}"#.to_owned())
        }
    };
    let mut scanned = 0usize;
    let dst_canon = fs::canonicalize(dst).ok();
    walk_source_lints(
        src,
        src,
        dst_canon.as_deref(),
        &mut scanned,
        &mut diagnostics,
    );
    StudioSnapshot {
        generation,
        build_ok,
        build_error,
        audit_errors,
        audit_warnings,
        diagnostics,
        sarif,
    }
}
