use std::fs;
use std::path::{Component, Path, PathBuf};

use crate::error::{EngineError, Result};

pub const DEFAULT_MAX_FILE_BYTES: u64 = 16 * 1024 * 1024;

/// Validates a relative path string against NUL, backslashes, drive/absolute prefixes, and `..`.
pub fn validate_rel_path(rel: &str) -> Result<&str> {
    if rel.is_empty() || rel.contains('\0') || rel.contains('\\') {
        return Err(EngineError::UnsafePath(rel.to_owned()));
    }
    let clean = rel.trim_start_matches('/');
    if clean.is_empty() {
        return Err(EngineError::UnsafePath(rel.to_owned()));
    }
    for seg in clean.split('/') {
        if seg.is_empty() || seg == "." || seg == ".." {
            return Err(EngineError::UnsafePath(rel.to_owned()));
        }
    }
    Ok(clean)
}

/// Escapes HTML special characters for text and quoted attribute contexts.
pub fn escape_html(input: &str) -> String {
    let mut out = String::with_capacity(input.len());
    for ch in input.chars() {
        match ch {
            '&' => out.push_str("&amp;"),
            '<' => out.push_str("&lt;"),
            '>' => out.push_str("&gt;"),
            '"' => out.push_str("&quot;"),
            '\'' => out.push_str("&#39;"),
            _ => out.push(ch),
        }
    }
    out
}

/// Canonical filesystem root that rejects symlinks on every path segment and caps read sizes.
#[derive(Debug, Clone)]
pub struct SafeRoot {
    root: PathBuf,
}

impl SafeRoot {
    pub fn open(dir: impl AsRef<Path>) -> Result<Self> {
        let p = dir.as_ref();
        let meta = fs::symlink_metadata(p)?;
        if meta.file_type().is_symlink() {
            return Err(EngineError::SymlinkRejected(p.display().to_string()));
        }
        let root = fs::canonicalize(p)?;
        if !root.is_dir() {
            return Err(EngineError::InvalidInput(format!(
                "not a directory: {}",
                root.display()
            )));
        }
        Ok(Self { root })
    }

    pub fn path(&self) -> &Path {
        &self.root
    }

    /// Resolves `rel` strictly inside `self.root`, rejecting any symlink segment.
    pub fn resolve_existing(&self, rel: &str) -> Result<PathBuf> {
        let clean = validate_rel_path(rel)?;
        let mut cur = self.root.clone();
        for comp in Path::new(clean).components() {
            match comp {
                Component::Normal(seg) => cur.push(seg),
                _ => return Err(EngineError::UnsafePath(rel.to_owned())),
            }
            let meta = fs::symlink_metadata(&cur)?;
            if meta.file_type().is_symlink() {
                return Err(EngineError::SymlinkRejected(cur.display().to_string()));
            }
        }
        let real = fs::canonicalize(&cur)?;
        if !real.starts_with(&self.root) {
            return Err(EngineError::UnsafePath(rel.to_owned()));
        }
        Ok(real)
    }

    /// Checks all existing parent segments under `self.root` for symlinks before writing.
    pub fn prepare_output(&self, rel: &str) -> Result<PathBuf> {
        let clean = validate_rel_path(rel)?;
        let mut cur = self.root.clone();
        for comp in Path::new(clean).components() {
            match comp {
                Component::Normal(seg) => cur.push(seg),
                _ => return Err(EngineError::UnsafePath(rel.to_owned())),
            }
            if let Ok(meta) = fs::symlink_metadata(&cur) {
                if meta.file_type().is_symlink() {
                    return Err(EngineError::SymlinkRejected(cur.display().to_string()));
                }
            }
        }
        if !cur.starts_with(&self.root) {
            return Err(EngineError::UnsafePath(rel.to_owned()));
        }
        Ok(cur)
    }

    pub fn read_utf8(&self, rel: &str, max_bytes: u64) -> Result<String> {
        let target = self.resolve_existing(rel)?;
        let meta = fs::metadata(&target)?;
        if meta.len() > max_bytes {
            return Err(EngineError::TooLarge {
                path: rel.to_owned(),
                max_bytes,
            });
        }
        Ok(fs::read_to_string(target)?)
    }

    pub fn write_atomic(&self, rel: &str, bytes: &[u8]) -> Result<PathBuf> {
        let dest = self.prepare_output(rel)?;
        let parent = dest
            .parent()
            .ok_or_else(|| EngineError::UnsafePath(rel.to_owned()))?;
        fs::create_dir_all(parent)?;
        let tmp = parent.join(format!(
            ".{}.tmp.{}",
            dest.file_name().and_then(|n| n.to_str()).unwrap_or("out"),
            std::process::id()
        ));
        fs::write(&tmp, bytes)?;
        fs::rename(&tmp, &dest)?;
        Ok(dest)
    }
}
