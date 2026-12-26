use std::collections::HashMap;
use std::path::Path;

use jekyll_modootoday_core::{AuditFinding, AuditReport, Result, SafeRoot};
use rayon::prelude::*;
use serde::{Deserialize, Serialize};

use crate::extra::check_a11y;
use crate::extra::collect::{
    audit_css, collect_dir, resolve_html, verify_cross_refs, MAX_FILE_BYTES,
};
use crate::jsonld::check_jsonld;
use crate::links::{
    check_links_with_baseurl, collect_cross_page_fragments, extract_ids, normalize_baseurl,
};
use crate::twins::check_twin_link_with_baseurl;

const CHUNK_SIZE: usize = 1024;
type CrossRef = (String, String, String, String);
type CrossRefMap = HashMap<String, Vec<(String, String, String)>>;

/// Configuration for running a structural HTML audit over a built site directory.
#[derive(Debug, Clone, Default, Serialize, Deserialize)]
pub struct AuditConfig {
    pub site_dir: String,
    #[serde(default)]
    pub baseurl: String,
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
    let mut c = collect_dir(safe.path(), "")?;
    c.html_files.sort();
    c.css_files.sort();

    let mut findings: Vec<AuditFinding> = Vec::new();
    let mut cross_refs: CrossRefMap = HashMap::new();
    for chunk in c.html_files.chunks(CHUNK_SIZE) {
        let parts: Vec<(Vec<AuditFinding>, Vec<CrossRef>)> = chunk
            .par_iter()
            .map(|rel| match safe.read_utf8(rel, MAX_FILE_BYTES) {
                Ok(html) => {
                    let ids = extract_ids(&html);
                    let mut out =
                        check_links_with_baseurl(rel, &html, &c.known_urls, &ids, &baseurl);
                    out.extend(check_jsonld(rel, &html));
                    out.extend(check_twin_link_with_baseurl(
                        rel,
                        &html,
                        &c.known_files,
                        &baseurl,
                    ));
                    out.extend(check_a11y(rel, &html));
                    let refs = collect_cross_page_fragments(&html, &baseurl)
                        .into_iter()
                        .filter_map(|(url, frag)| {
                            let file = resolve_html(&url, &c.url_to_file)?.to_owned();
                            Some((file, rel.clone(), url, frag))
                        })
                        .collect();
                    (out, refs)
                }
                Err(err) => (
                    vec![AuditFinding {
                        severity: "error".to_owned(),
                        rule: err.code().to_owned(),
                        path: rel.clone(),
                        message: err.to_string(),
                    }],
                    Vec::new(),
                ),
            })
            .collect();
        for (mut out, refs) in parts {
            findings.append(&mut out);
            for (target_file, src_rel, url, frag) in refs {
                cross_refs
                    .entry(target_file)
                    .or_default()
                    .push((src_rel, url, frag));
            }
        }
    }
    findings.extend(verify_cross_refs(&safe, cross_refs));
    findings.extend(audit_css(&safe, &c.css_files));
    findings.sort_by(|a, b| {
        a.path
            .cmp(&b.path)
            .then_with(|| a.rule.cmp(&b.rule))
            .then_with(|| a.message.cmp(&b.message))
    });
    let errors = findings.iter().filter(|f| f.severity == "error").count();
    let warnings = findings.iter().filter(|f| f.severity == "warning").count();
    Ok(AuditReport {
        files_scanned: c.html_files.len(),
        errors,
        warnings,
        findings,
    })
}
