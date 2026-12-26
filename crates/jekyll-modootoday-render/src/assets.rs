use std::collections::HashSet;
use std::fs;
use std::path::{Path, PathBuf};

use jekyll_modootoday_core::Result;

pub use crate::standalone::css_copy::copy_css_dir;
use crate::standalone::css_copy::{
    ensure_safe_parent, is_normal_rel, is_unchanged, safe_assets_dir,
};

/// Safely copies static files from `src/assets` into `dest/assets`, skipping symlinks.
pub fn copy_assets(src_root: &Path, dest_root: &Path) -> Result<usize> {
    copy_theme_and_site_assets(None, src_root, dest_root)
}

/// Copies `theme_root/assets/` (skipping `.scss` sources) and `src_root/assets/` into
/// `dest_root/assets/`. Site assets take precedence over theme assets. Symlinks and path
/// escapes are skipped, and unchanged files are skipped by comparing `(len, modified)`.
pub fn copy_theme_and_site_assets(
    theme_root: Option<&Path>,
    src_root: &Path,
    dest_root: &Path,
) -> Result<usize> {
    let dst_assets = dest_root.join("assets");
    let mut site_rels = HashSet::new();
    let mut count = 0usize;
    if let Some(root) = safe_assets_dir(&src_root.join("assets")) {
        copy_tree(
            &root,
            &root,
            Path::new(""),
            &dst_assets,
            None,
            Some(&mut site_rels),
            None,
            &mut count,
        )?;
    }
    if let Some(tr) = theme_root {
        if let Some(root) = safe_assets_dir(&tr.join("assets")) {
            copy_tree(
                &root,
                &root,
                Path::new(""),
                &dst_assets,
                Some(&site_rels),
                None,
                Some("scss"),
                &mut count,
            )?;
        }
    }
    Ok(count)
}

#[allow(clippy::too_many_arguments)]
fn copy_tree(
    canon_root: &Path,
    dir: &Path,
    rel_dir: &Path,
    dst_root: &Path,
    skip: Option<&HashSet<PathBuf>>,
    mut record: Option<&mut HashSet<PathBuf>>,
    skip_ext: Option<&str>,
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
            copy_tree(
                canon_root,
                &canon,
                &rel,
                dst_root,
                skip,
                record.as_deref_mut(),
                skip_ext,
                count,
            )?;
        } else if meta.is_file() {
            if skip_ext.is_some_and(|x| path.extension().is_some_and(|e| e.eq_ignore_ascii_case(x)))
            {
                continue;
            }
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
            ensure_safe_parent(&target, dst_root)?;
            fs::copy(&canon, &target)?;
            *count += 1;
        }
    }
    Ok(())
}
