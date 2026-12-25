use std::fs;
use std::path::Path;

use jekyll_modootoday_core::{EngineError, Result};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ScannedFile {
    pub rel_path: String,
    pub mtime_secs: u64,
    pub mtime_nanos: u32,
    pub size: u64,
}

const SKIP_DIRS: &[&str] = &[
    ".git",
    ".jekyll-cache",
    "_site",
    "node_modules",
    "crates",
    "_layouts",
    "_includes",
    "_sass",
    "_data",
];

/// Walks `root` deterministically, skipping symlinks and build/cache/underscore directories.
pub fn scan_markdown_files(root: &Path) -> Result<Vec<ScannedFile>> {
    let mut out = Vec::new();
    walk(root, root, &mut out)?;
    out.sort_by(|a, b| a.rel_path.cmp(&b.rel_path));
    Ok(out)
}

fn walk(root: &Path, dir: &Path, out: &mut Vec<ScannedFile>) -> Result<()> {
    for entry in fs::read_dir(dir)? {
        let entry = entry?;
        let path = entry.path();
        let meta = fs::symlink_metadata(&path)?;
        if meta.file_type().is_symlink() {
            continue;
        }
        let name = entry.file_name().to_string_lossy().to_string();
        if meta.is_dir() {
            if SKIP_DIRS.contains(&name.as_str()) {
                continue;
            }
            walk(root, &path, out)?;
        } else if meta.is_file() && (name.ends_with(".md") || name.ends_with(".markdown")) {
            let rel = path
                .strip_prefix(root)
                .map_err(|e| EngineError::UnsafePath(e.to_string()))?;
            let rel_path = rel
                .components()
                .map(|c| c.as_os_str().to_string_lossy().to_string())
                .collect::<Vec<_>>()
                .join("/");
            let (mtime_secs, mtime_nanos) = meta
                .modified()
                .ok()
                .and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok())
                .map(|d| (d.as_secs(), d.subsec_nanos()))
                .unwrap_or((0, 0));
            out.push(ScannedFile {
                rel_path,
                mtime_secs,
                mtime_nanos,
                size: meta.len(),
            });
        }
    }
    Ok(())
}
