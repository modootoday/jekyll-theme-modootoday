use std::collections::BTreeMap;

use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct BacklinkEntry {
    pub url: String,
    pub title: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct CrumbEntry {
    pub url: String,
    pub title: String,
}

/// Precomputed `_data/build_index.json` schema v1 (adr:modootoday/20261225052001).
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct BuildIndex {
    pub version: u32,
    pub page_urls_bar: String,
    pub twins: BTreeMap<String, String>,
    pub backlinks: BTreeMap<String, Vec<BacklinkEntry>>,
    pub crumbs: BTreeMap<String, Vec<CrumbEntry>>,
}

impl Default for BuildIndex {
    fn default() -> Self {
        Self {
            version: 1,
            page_urls_bar: "||".to_owned(),
            twins: BTreeMap::new(),
            backlinks: BTreeMap::new(),
            crumbs: BTreeMap::new(),
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct MarkdownItem {
    pub id: String,
    pub source: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct RenderedHeading {
    pub level: u8,
    pub id: String,
    pub text: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct MarkdownResult {
    pub id: String,
    pub html: String,
    pub headings: Vec<RenderedHeading>,
    pub links: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct AuditFinding {
    pub severity: String,
    pub rule: String,
    pub path: String,
    pub message: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct AuditReport {
    pub files_scanned: usize,
    pub errors: usize,
    pub warnings: usize,
    pub findings: Vec<AuditFinding>,
}
