use std::collections::HashSet;
use std::fs;
use std::path::{Path, PathBuf};

use jekyll_modootoday_core::{AuditFinding, AuditReport, Result, SafeRoot};
use rayon::prelude::*;
use serde::{Deserialize, Serialize};

use crate::jsonld::check_jsonld;
use crate::links::{check_links_with_baseurl, extract_ids, normalize_baseurl};
use crate::twins::check_twin_link_with_baseurl;

const CHUNK_SIZE: usize = 1024;
const MAX_HTML_BYTES: u64 = 4 * 1024 * 1024;

/// Configuration for running a structural HTML audit over a built site directory.
#[derive(Debug, Clone, Default, Serialize, Deserialize)]
pub struct AuditConfig {
    pub site_dir: String,
    #[serde(default)]
    pub baseurl: String,
}

#[derive(Default)]
struct Collected {
    html_files: Vec<String>,
    known_files: HashSet<String>,
    known_urls: HashSet<String>,
}

impl Collected {
    fn merge(&mut self, other: Self) {
        self.html_files.extend(other.html_files);
        self.known_files.extend(other.known_files);
        self.known_urls.extend(other.known_urls);
    }
}

/// Runs a bounded-RSS parallel structural audit over all HTML files inside `site_dir`.
pub fn audit_site(site_dir: impl AsRef<Path>) -> Result<AuditReport> {
    let cfg = AuditConfig {
        site_dir: site_dir.as_ref().to_string_lossy().into_owned(),
        baseurl: String::new(),
    };
    audit_site_with_config(&cfg)
}

/// Runs a bounded-RSS parallel structural audit honoring `cfg.baseurl` prefix stripping.
pub fn audit_site_with_config(cfg: &AuditConfig) -> Result<AuditReport> {
    let safe = SafeRoot::open(&cfg.site_dir)?;
    let baseurl = normalize_baseurl(&cfg.baseurl);
    let mut collected = collect_dir(safe.path(), "")?;
    collected.html_files.sort();

    let mut findings: Vec<AuditFinding> = Vec::new();
    for chunk in collected.html_files.chunks(CHUNK_SIZE) {
        let mut part: Vec<AuditFinding> = chunk
            .par_iter()
            .flat_map(|rel| match safe.read_utf8(rel, MAX_HTML_BYTES) {
                Ok(html) => {
                    let ids = extract_ids(&html);
                    let urls = &collected.known_urls;
                    let mut out = check_links_with_baseurl(rel, &html, urls, &ids, &baseurl);
                    out.extend(check_jsonld(rel, &html));
                    let files = &collected.known_files;
                    out.extend(check_twin_link_with_baseurl(rel, &html, files, &baseurl));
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
        files_scanned: collected.html_files.len(),
        errors,
        warnings,
        findings,
    })
}

fn collect_dir(dir: &Path, prefix: &str) -> Result<Collected> {
    let mut local = Collected::default();
    let mut subdirs: Vec<(PathBuf, String)> = Vec::new();
    for entry in fs::read_dir(dir)? {
        let entry = entry?;
        let path = entry.path();
        let meta = fs::symlink_metadata(&path)?;
        if meta.file_type().is_symlink() {
            continue;
        }
        let name = entry.file_name();
        let name_str = name.to_string_lossy();
        let rel = if prefix.is_empty() {
            name_str.into_owned()
        } else {
            format!("{prefix}/{name_str}")
        };
        if meta.is_dir() {
            subdirs.push((path, rel));
            continue;
        }
        if !meta.is_file() {
            continue;
        }
        local.known_urls.insert(format!("/{rel}"));
        if rel == "index.html" {
            local.known_urls.insert("/".to_owned());
        } else if let Some(dir_rel) = rel.strip_suffix("/index.html") {
            local.known_urls.insert(format!("/{dir_rel}/"));
        } else if let Some(stem) = rel.strip_suffix(".html") {
            local.known_urls.insert(format!("/{stem}/"));
            local.known_urls.insert(format!("/{stem}"));
        }
        if rel.ends_with(".html") {
            local.html_files.push(rel.clone());
        }
        local.known_files.insert(rel);
    }
    if subdirs.len() == 1 {
        local.merge(collect_dir(&subdirs[0].0, &subdirs[0].1)?);
    } else if subdirs.len() > 1 {
        let sub_results: Result<Vec<Collected>> = subdirs
            .into_par_iter()
            .map(|(sub, rel)| collect_dir(&sub, &rel))
            .collect();
        for sub in sub_results? {
            local.merge(sub);
        }
    }
    Ok(local)
}
