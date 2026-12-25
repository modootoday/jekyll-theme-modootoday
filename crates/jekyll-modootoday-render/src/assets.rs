use std::fs;
use std::path::Path;

use jekyll_modootoday_core::Result;

/// Safely copies static files from `src/assets` into `dest/assets`, skipping symlinks.
pub fn copy_assets(src_root: &Path, dest_root: &Path) -> Result<usize> {
    let assets_src = src_root.join("assets");
    if !assets_src.is_dir() {
        return Ok(0);
    }
    let meta = fs::symlink_metadata(&assets_src)?;
    if meta.file_type().is_symlink() {
        return Ok(0);
    }
    let mut count = 0usize;
    copy_dir(&assets_src, &dest_root.join("assets"), &mut count)?;
    Ok(count)
}

fn copy_dir(src: &Path, dst: &Path, count: &mut usize) -> Result<()> {
    fs::create_dir_all(dst)?;
    for entry in fs::read_dir(src)? {
        let entry = entry?;
        let path = entry.path();
        let meta = fs::symlink_metadata(&path)?;
        if meta.file_type().is_symlink() {
            continue;
        }
        let target = dst.join(entry.file_name());
        if meta.is_dir() {
            copy_dir(&path, &target, count)?;
        } else if meta.is_file() {
            fs::copy(&path, &target)?;
            *count += 1;
        }
    }
    Ok(())
}
