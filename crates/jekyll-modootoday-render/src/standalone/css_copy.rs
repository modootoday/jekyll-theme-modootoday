use std::fs;
use std::path::{Component, Path, PathBuf};

use jekyll_modootoday_core::{EngineError, Result};

/// Copies precompiled `.css` files from `css_dir` into `dest_root/assets/css/`,
/// skipping symlinks, path escapes, and unchanged files.
pub fn copy_css_dir(css_dir: &Path, dest_root: &Path) -> Result<usize> {
    let Some(root) = safe_assets_dir(css_dir) else {
        return Ok(0);
    };
    let dst_css = dest_root.join("assets/css");
    let mut count = 0usize;
    copy_css_tree(&root, &root, Path::new(""), &dst_css, &mut count)?;
    Ok(count)
}

pub(crate) fn safe_assets_dir(dir: &Path) -> Option<PathBuf> {
    let meta = fs::symlink_metadata(dir).ok()?;
    if meta.file_type().is_symlink() || !meta.is_dir() {
        return None;
    }
    fs::canonicalize(dir).ok()
}

pub(crate) fn is_normal_rel(rel: &Path) -> bool {
    rel.components().all(|c| matches!(c, Component::Normal(_)))
}

pub(crate) fn is_unchanged(src_meta: &fs::Metadata, dst_path: &Path) -> Result<bool> {
    let Ok(dst_meta) = fs::symlink_metadata(dst_path) else {
        return Ok(false);
    };
    if dst_meta.file_type().is_symlink() {
        return Err(EngineError::SymlinkRejected(dst_path.display().to_string()));
    }
    if !dst_meta.is_file() || dst_meta.len() != src_meta.len() {
        return Ok(false);
    }
    Ok(matches!(
        (src_meta.modified().ok(), dst_meta.modified().ok()),
        (Some(sm), Some(dm)) if dm >= sm
    ))
}

pub(crate) fn ensure_safe_parent(target: &Path, dst_root: &Path) -> Result<()> {
    let Some(parent) = target.parent() else {
        return Ok(());
    };
    let mut cur = parent;
    while cur.starts_with(dst_root) && cur != dst_root {
        if fs::symlink_metadata(cur).is_ok_and(|m| m.file_type().is_symlink()) {
            return Err(EngineError::SymlinkRejected(cur.display().to_string()));
        }
        cur = match cur.parent() {
            Some(p) => p,
            None => break,
        };
    }
    fs::create_dir_all(parent)?;
    Ok(())
}

fn copy_css_tree(
    canon_root: &Path,
    dir: &Path,
    rel_dir: &Path,
    dst_root: &Path,
    count: &mut usize,
) -> Result<()> {
    let Ok(rd) = fs::read_dir(dir) else {
        return Ok(());
    };
    for entry in rd {
        let entry = entry?;
        let path = entry.path();
        let Ok(meta) = fs::symlink_metadata(&path) else {
            continue;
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
            copy_css_tree(canon_root, &canon, &rel, dst_root, count)?;
        } else if meta.is_file()
            && path
                .extension()
                .is_some_and(|e| e.eq_ignore_ascii_case("css"))
        {
            let target = dst_root.join(&rel);
            if is_unchanged(&meta, &target)? {
                continue;
            }
            ensure_safe_parent(&target, dst_root)?;
            fs::copy(&canon, &target)?;
            *count += 1;
        }
    }
    Ok(())
}
