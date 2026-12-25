use std::collections::HashSet;
use std::fs;
use std::path::Path;

use jekyll_modootoday_core::{AuditFinding, AuditReport, EngineError, Result, SafeRoot};
use rayon::prelude::*;

use crate::jsonld::check_jsonld;
use crate::links::{check_links, extract_ids};
use crate::twins::check_twin_link;

const CHUNK_SIZE: usize = 1024;
const MAX_HTML_BYTES: u64 = 4 * 1024 * 1024;

/// Runs a bounded-RSS parallel structural audit over all HTML files inside `site_dir`.
pub fn audit_site(site_dir: impl AsRef<Path>) -> Result<AuditReport> {
    let safe = SafeRoot::open(site_dir)?;
    let mut html_files = Vec::new();
    let mut known_files = HashSet::new();
    let mut known_urls = HashSet::new();
    collect(
        safe.path(),
        safe.path(),
        &mut html_files,
        &mut known_files,
        &mut known_urls,
    )?;
    html_files.sort();

    let mut findings: Vec<AuditFinding> = Vec::new();
    for chunk in html_files.chunks(CHUNK_SIZE) {
        let mut part: Vec<AuditFinding> = chunk
            .par_iter()
            .flat_map(|rel| match safe.read_utf8(rel, MAX_HTML_BYTES) {
                Ok(html) => {
                    let ids = extract_ids(&html);
                    let mut out = check_links(rel, &html, &known_urls, &ids);
                    out.extend(check_jsonld(rel, &html));
                    out.extend(check_twin_link(rel, &html, &known_files));
                    out
                }
                Err(err) => vec![AuditFinding {
                    severity: "error".to_owned(),
                    rule: err.code().to_owned(),
                    path: rel.clone(),
                    message: err.to_string(),
                }],
            })
            .collect();
        findings.append(&mut part);
    }
    findings.sort_by(|a, b| {
        a.path
            .cmp(&b.path)
            .then_with(|| a.rule.cmp(&b.rule))
            .then_with(|| a.message.cmp(&b.message))
    });
    let errors = findings.iter().filter(|f| f.severity == "error").count();
    let warnings = findings.iter().filter(|f| f.severity == "warning").count();
    Ok(AuditReport {
        files_scanned: html_files.len(),
        errors,
        warnings,
        findings,
    })
}

fn collect(
    root: &Path,
    dir: &Path,
    html_files: &mut Vec<String>,
    known_files: &mut HashSet<String>,
    known_urls: &mut HashSet<String>,
) -> Result<()> {
    for entry in fs::read_dir(dir)? {
        let entry = entry?;
        let path = entry.path();
        let meta = fs::symlink_metadata(&path)?;
        if meta.file_type().is_symlink() {
            continue;
        }
        if meta.is_dir() {
            collect(root, &path, html_files, known_files, known_urls)?;
            continue;
        }
        if !meta.is_file() {
            continue;
        }
        let rel = path
            .strip_prefix(root)
            .map_err(|e| EngineError::UnsafePath(e.to_string()))?
            .components()
            .map(|c| c.as_os_str().to_string_lossy().to_string())
            .collect::<Vec<_>>()
            .join("/");
        known_files.insert(rel.clone());
        known_urls.insert(format!("/{rel}"));
        if rel == "index.html" {
            known_urls.insert("/".to_owned());
        } else if let Some(dir_rel) = rel.strip_suffix("/index.html") {
            known_urls.insert(format!("/{dir_rel}/"));
        }
        if rel.ends_with(".html") {
            html_files.push(rel);
        }
    }
    Ok(())
}
