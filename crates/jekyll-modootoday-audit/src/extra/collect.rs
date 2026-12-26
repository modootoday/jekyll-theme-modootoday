use std::collections::{HashMap, HashSet};
use std::fs;
use std::path::{Path, PathBuf};

use jekyll_modootoday_core::{AuditFinding, Result, SafeRoot};
use rayon::prelude::*;

use crate::extra::{check_css, collect_defined_css_vars};
use crate::links::extract_ids;

pub(crate) const MAX_FILE_BYTES: u64 = 4 * 1024 * 1024;

#[derive(Default)]
pub(crate) struct Collected {
    pub(crate) html_files: Vec<String>,
    pub(crate) css_files: Vec<String>,
    pub(crate) known_files: HashSet<String>,
    pub(crate) known_urls: HashSet<String>,
    pub(crate) url_to_file: HashMap<String, String>,
}

impl Collected {
    fn merge(&mut self, other: Self) {
        self.html_files.extend(other.html_files);
        self.css_files.extend(other.css_files);
        self.known_files.extend(other.known_files);
        self.known_urls.extend(other.known_urls);
        self.url_to_file.extend(other.url_to_file);
    }
}

pub(crate) fn resolve_html<'a>(url: &str, map: &'a HashMap<String, String>) -> Option<&'a str> {
    map.get(url)
        .or_else(|| (!url.ends_with('/')).then(|| map.get(&format!("{url}/")))?)
        .map(String::as_str)
}

pub(crate) fn verify_cross_refs(
    safe: &SafeRoot,
    refs: HashMap<String, Vec<(String, String, String)>>,
) -> Vec<AuditFinding> {
    refs.into_par_iter()
        .flat_map(|(target, list)| {
            let Ok(html) = safe.read_utf8(&target, MAX_FILE_BYTES) else {
                return Vec::new();
            };
            let ids = extract_ids(&html);
            let mut seen = HashSet::new();
            list.into_iter()
                .filter(|(_, _, f)| !ids.contains(f.as_str()))
                .filter(|(s, u, f)| seen.insert((s.clone(), u.clone(), f.clone())))
                .map(|(src, url, frag)| AuditFinding {
                    severity: "warning".to_owned(),
                    rule: "missing_fragment".to_owned(),
                    path: src,
                    message: format!("missing fragment target {url}#{frag}"),
                })
                .collect::<Vec<_>>()
        })
        .collect()
}

pub(crate) fn audit_css(safe: &SafeRoot, css_files: &[String]) -> Vec<AuditFinding> {
    if css_files.is_empty() {
        return Vec::new();
    }
    let loaded: Vec<(&String, String)> = css_files
        .par_iter()
        .filter_map(|rel| safe.read_utf8(rel, MAX_FILE_BYTES).ok().map(|s| (rel, s)))
        .collect();
    let mut vars = HashSet::new();
    for (_, css) in &loaded {
        collect_defined_css_vars(css, &mut vars);
    }
    loaded
        .par_iter()
        .flat_map(|(rel, css)| check_css(rel, css, &vars))
        .collect()
}

pub(crate) fn collect_dir(dir: &Path, prefix: &str) -> Result<Collected> {
    let mut local = Collected::default();
    let mut subdirs: Vec<(PathBuf, String)> = Vec::new();
    for entry in fs::read_dir(dir)? {
        let entry = entry?;
        let path = entry.path();
        let meta = fs::symlink_metadata(&path)?;
        if meta.file_type().is_symlink() {
            continue;
        }
        let name = entry.file_name().to_string_lossy().into_owned();
        let rel = if prefix.is_empty() {
            name
        } else {
            format!("{prefix}/{name}")
        };
        if meta.is_dir() {
            subdirs.push((path, rel));
            continue;
        }
        if !meta.is_file() {
            continue;
        }
        register_file(&mut local, rel);
    }
    if subdirs.len() == 1 {
        local.merge(collect_dir(&subdirs[0].0, &subdirs[0].1)?);
    } else if subdirs.len() > 1 {
        let subs: Result<Vec<Collected>> = subdirs
            .into_par_iter()
            .map(|(p, r)| collect_dir(&p, &r))
            .collect();
        for s in subs? {
            local.merge(s);
        }
    }
    Ok(local)
}

fn register_file(local: &mut Collected, rel: String) {
    local.known_urls.insert(format!("/{rel}"));
    if rel == "index.html" {
        local.known_urls.insert("/".to_owned());
        local.url_to_file.insert("/".to_owned(), rel.clone());
    } else if let Some(d) = rel.strip_suffix("/index.html") {
        let u = format!("/{d}/");
        local.known_urls.insert(u.clone());
        local.url_to_file.insert(u, rel.clone());
    } else if let Some(s) = rel.strip_suffix(".html") {
        for u in [format!("/{s}/"), format!("/{s}")] {
            local.known_urls.insert(u.clone());
            local.url_to_file.insert(u, rel.clone());
        }
    }
    if rel.ends_with(".html") {
        local.url_to_file.insert(format!("/{rel}"), rel.clone());
        local.html_files.push(rel.clone());
    } else if rel.ends_with(".css") {
        local.css_files.push(rel.clone());
    }
    local.known_files.insert(rel);
}
