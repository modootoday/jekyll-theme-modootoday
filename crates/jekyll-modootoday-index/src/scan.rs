use std::fs;
use std::path::Path;

use jekyll_modootoday_core::{EngineError, Result};
use rayon::prelude::*;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScannedFile {
    pub rel_path: String,
    pub mtime_secs: u64,
    pub mtime_nanos: u32,
    pub size: u64,
}

const SKIP_DIRS: &[&str] = &[
    ".git",
    ".github",
    ".bundle",
    ".jekyll-cache",
    "_site",
    "_drafts",
    "node_modules",
    "vendor",
    "crates",
    "_layouts",
    "_includes",
    "_sass",
    "_data",
];

/// Walks `root` in parallel across subdirectories and returns deterministically sorted files,
/// skipping symlinks and build/cache/underscore directories.
pub fn scan_markdown_files(root: &Path) -> Result<Vec<ScannedFile>> {
    let mut out = walk(root, root)?;
    out.sort_by(|a, b| a.rel_path.cmp(&b.rel_path));
    Ok(out)
}

fn walk(root: &Path, dir: &Path) -> Result<Vec<ScannedFile>> {
    let mut files = Vec::new();
    let mut subdirs = Vec::new();
    for entry in fs::read_dir(dir)? {
        let entry = entry?;
        let path = entry.path();
        let meta = fs::symlink_metadata(&path)?;
        if meta.file_type().is_symlink() {
            continue;
        }
        let name = entry.file_name();
        let name_str = name.to_string_lossy();
        if meta.is_dir() {
            if !SKIP_DIRS.contains(&name_str.as_ref()) {
                subdirs.push(path);
            }
        } else if meta.is_file() && (name_str.ends_with(".md") || name_str.ends_with(".markdown")) {
            let rel = path
                .strip_prefix(root)
                .map_err(|e| EngineError::UnsafePath(e.to_string()))?;
            let rel_path = rel
                .components()
                .map(|c| c.as_os_str().to_string_lossy().into_owned())
                .collect::<Vec<_>>()
                .join("/");
            let (mtime_secs, mtime_nanos) = meta
                .modified()
                .ok()
                .and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok())
                .map(|d| (d.as_secs(), d.subsec_nanos()))
                .unwrap_or((0, 0));
            files.push(ScannedFile {
                rel_path,
                mtime_secs,
                mtime_nanos,
                size: meta.len(),
            });
        }
    }
    if subdirs.len() == 1 {
        files.append(&mut walk(root, &subdirs[0])?);
    } else if subdirs.len() > 1 {
        let nested: Vec<Vec<ScannedFile>> = subdirs
            .into_par_iter()
            .map(|sub| walk(root, &sub))
            .collect::<Result<Vec<_>>>()?;
        for mut batch in nested {
            files.append(&mut batch);
        }
    }
    Ok(files)
}
