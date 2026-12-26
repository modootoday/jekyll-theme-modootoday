use std::collections::HashSet;
use std::fs;
use std::path::{Component, Path, PathBuf};

use jekyll_modootoday_core::{EngineError, Result};

/// Safely copies static files from `src/assets` into `dest/assets`, skipping symlinks.
pub fn copy_assets(src_root: &Path, dest_root: &Path) -> Result<usize> {
    copy_theme_and_site_assets(None, src_root, dest_root)
}

/// Copies `theme_root/assets/` then `src_root/assets/` into `dest_root/assets/`.
/// Site assets take precedence over theme assets. Symlinks and path escapes are skipped,
/// and unchanged files are skipped by comparing `(len, modified)`.
pub fn copy_theme_and_site_assets(
    theme_root: Option<&Path>,
    src_root: &Path,
    dest_root: &Path,
) -> Result<usize> {
    let dst_assets = dest_root.join("assets");
    let mut site_rels = HashSet::new();
    let mut count = 0usize;

    // Copy site assets first and record relative paths so theme assets never overwrite them.
    if let Some(root) = safe_assets_root(src_root) {
        copy_tree(
            &root,
            &root,
            Path::new(""),
            &dst_assets,
            None,
            Some(&mut site_rels),
            &mut count,
        )?;
    }
    if let Some(tr) = theme_root {
        if let Some(root) = safe_assets_root(tr) {
            copy_tree(
                &root,
                &root,
                Path::new(""),
                &dst_assets,
                Some(&site_rels),
                None,
                &mut count,
            )?;
        }
    }
    Ok(count)
}

fn safe_assets_root(base: &Path) -> Option<PathBuf> {
    let assets = base.join("assets");
    let meta = fs::symlink_metadata(&assets).ok()?;
    if meta.file_type().is_symlink() || !meta.is_dir() {
        return None;
    }
    fs::canonicalize(&assets).ok()
}

fn is_normal_rel(rel: &Path) -> bool {
    rel.components().all(|c| matches!(c, Component::Normal(_)))
}

fn is_unchanged(src_meta: &fs::Metadata, dst_path: &Path) -> Result<bool> {
    let Ok(dst_meta) = fs::symlink_metadata(dst_path) else {
        return Ok(false);
    };
    if dst_meta.file_type().is_symlink() {
        return Err(EngineError::SymlinkRejected(dst_path.display().to_string()));
    }
    if !dst_meta.is_file() || dst_meta.len() != src_meta.len() {
        return Ok(false);
    }
    Ok(match (src_meta.modified().ok(), dst_meta.modified().ok()) {
        (Some(sm), Some(dm)) => dm >= sm,
        _ => false,
    })
}

fn copy_tree(
    canon_root: &Path,
    dir: &Path,
    rel_dir: &Path,
    dst_root: &Path,
    skip: Option<&HashSet<PathBuf>>,
    mut record: Option<&mut HashSet<PathBuf>>,
    count: &mut usize,
) -> Result<()> {
    let rd = match fs::read_dir(dir) {
        Ok(r) => r,
        Err(_) => return Ok(()),
    };
    for entry in rd {
        let entry = entry?;
        let path = entry.path();
        let meta = match fs::symlink_metadata(&path) {
            Ok(m) => m,
            Err(_) => continue,
        };
        if meta.file_type().is_symlink() {
            continue;
        }
        let Ok(canon) = fs::canonicalize(&path) else {
            continue;
        };
        if !canon.starts_with(canon_root) {
            continue;
        }
        let rel = rel_dir.join(entry.file_name());
        if !is_normal_rel(&rel) {
            continue;
        }
        if meta.is_dir() {
            let rec_ref = record.as_deref_mut();
            copy_tree(canon_root, &canon, &rel, dst_root, skip, rec_ref, count)?;
        } else if meta.is_file() {
            if skip.is_some_and(|s| s.contains(&rel)) {
                continue;
            }
            if let Some(rec) = record.as_deref_mut() {
                rec.insert(rel.clone());
            }
            let target = dst_root.join(&rel);
            if is_unchanged(&meta, &target)? {
                continue;
            }
            if let Some(parent) = target.parent() {
                let mut cur = parent;
                while cur.starts_with(dst_root) && cur != dst_root {
                    if fs::symlink_metadata(cur).is_ok_and(|m| m.file_type().is_symlink()) {
                        return Err(EngineError::SymlinkRejected(cur.display().to_string()));
                    }
                    match cur.parent() {
                        Some(p) => cur = p,
                        None => break,
                    }
                }
                fs::create_dir_all(parent)?;
            }
            fs::copy(&canon, &target)?;
            *count += 1;
        }
    }
    Ok(())
}
