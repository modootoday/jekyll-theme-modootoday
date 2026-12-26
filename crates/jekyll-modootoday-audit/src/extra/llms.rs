use std::fs;
use std::path::Path;

use jekyll_modootoday_core::{AuditFinding, Result, SafeRoot};

/// Checks built `llms*.txt` files against a UTF-8 token budget (ASCII/4 + non-ASCII/1.5).
pub fn check_llms_budget(site_dir: impl AsRef<Path>, budget: usize) -> Result<Vec<AuditFinding>> {
    let safe = SafeRoot::open(site_dir)?;
    let mut files = Vec::new();
    collect_llms(safe.path(), "", &mut files)?;
    files.sort();
    let mut findings = Vec::new();
    for rel in files {
        let text = safe.read_utf8(&rel, 32 * 1024 * 1024)?;
        let (mut ascii, mut non_ascii) = (0usize, 0usize);
        for ch in text.chars() {
            if ch.is_ascii() {
                ascii += 1;
            } else {
                non_ascii += 1;
            }
        }
        let tokens = ((ascii as f64 / 4.0) + (non_ascii as f64 / 1.5)).ceil() as usize;
        if tokens > budget {
            findings.push(AuditFinding {
                severity: "warning".to_owned(),
                rule: "llms_budget_exceeded".to_owned(),
                path: rel,
                message: format!("llms token budget exceeded ({tokens} > {budget} tokens)"),
            });
        }
    }
    Ok(findings)
}

fn collect_llms(dir: &Path, prefix: &str, out: &mut Vec<String>) -> Result<()> {
    for entry in fs::read_dir(dir)? {
        let entry = entry?;
        let meta = fs::symlink_metadata(entry.path())?;
        if meta.file_type().is_symlink() {
            continue;
        }
        let name = entry.file_name().to_string_lossy().into_owned();
        let rel = if prefix.is_empty() {
            name.clone()
        } else {
            format!("{prefix}/{name}")
        };
        if meta.is_dir() {
            collect_llms(&entry.path(), &rel, out)?;
        } else if meta.is_file()
            && (name == "llms.txt" || (name.starts_with("llms-") && name.ends_with(".txt")))
        {
            out.push(rel);
        }
    }
    Ok(())
}
