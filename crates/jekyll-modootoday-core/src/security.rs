use std::collections::HashSet;
use std::fs;
use std::io::ErrorKind;
use std::path::{Component, Path, PathBuf};
use std::sync::{Arc, RwLock};

use crate::error::{EngineError, Result};

pub const DEFAULT_MAX_FILE_BYTES: u64 = 16 * 1024 * 1024;

/// Validates a relative path string against NUL, backslashes, drive/absolute prefixes, and `..`.
pub fn validate_rel_path(rel: &str) -> Result<&str> {
    let clean = rel.trim_start_matches('/');
    let segs_bad = clean.split('/').any(|s| matches!(s, "" | "." | ".."));
    if rel.is_empty() || rel.contains(['\0', '\\']) || clean.is_empty() || segs_bad {
        return Err(EngineError::UnsafePath(rel.to_owned()));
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

fn lstat_ok(p: &Path, must_exist: bool) -> Result<Option<fs::Metadata>> {
    match fs::symlink_metadata(p) {
        Ok(m) if m.file_type().is_symlink() => {
            Err(EngineError::SymlinkRejected(p.display().to_string()))
        }
        Ok(m) => Ok(Some(m)),
        Err(e) if !must_exist && e.kind() == ErrorKind::NotFound => Ok(None),
        Err(e) => Err(e.into()),
    }
}

/// Canonical filesystem root that rejects symlinks, caches verified parent dirs, and caps reads.
#[derive(Debug, Clone)]
pub struct SafeRoot {
    root: PathBuf,
    verified_dirs: Arc<RwLock<HashSet<PathBuf>>>,
}

impl SafeRoot {
    pub fn open(dir: impl AsRef<Path>) -> Result<Self> {
        lstat_ok(dir.as_ref(), true)?;
        let root = fs::canonicalize(dir.as_ref())?;
        if !root.is_dir() {
            return Err(EngineError::InvalidInput(format!(
                "not a directory: {}",
                root.display()
            )));
        }
        Ok(Self {
            root: root.clone(),
            verified_dirs: Arc::new(RwLock::new(HashSet::from([root]))),
        })
    }

    pub fn path(&self) -> &Path {
        &self.root
    }
    pub fn cached_dir_count(&self) -> usize {
        self.verified_dirs.read().map(|g| g.len()).unwrap_or(0)
    }
    pub fn resolve_existing(&self, rel: &str) -> Result<PathBuf> {
        self.check_target(rel, true)
    }
    pub fn prepare_output(&self, rel: &str) -> Result<PathBuf> {
        self.check_target(rel, false)
    }

    fn check_target(&self, rel: &str, must_exist: bool) -> Result<PathBuf> {
        let rel_path = Path::new(validate_rel_path(rel)?);
        let parent_rel = rel_path.parent().unwrap_or_else(|| Path::new(""));
        let leaf = rel_path
            .file_name()
            .ok_or_else(|| EngineError::UnsafePath(rel.to_owned()))?;
        let parent_abs = self.root.join(parent_rel);
        if !self
            .verified_dirs
            .read()
            .is_ok_and(|g| g.contains(&parent_abs))
        {
            let (mut cur, mut dirs) = (self.root.clone(), Vec::new());
            for comp in parent_rel.components() {
                let Component::Normal(seg) = comp else {
                    return Err(EngineError::UnsafePath(rel.to_owned()));
                };
                cur.push(seg);
                match lstat_ok(&cur, must_exist)? {
                    Some(m) if m.is_dir() => dirs.push(cur.clone()),
                    Some(_) => return Err(EngineError::UnsafePath(rel.to_owned())),
                    None => break,
                }
            }
            if let Some(last) = dirs.last() {
                if !fs::canonicalize(last)?.starts_with(&self.root) {
                    return Err(EngineError::UnsafePath(rel.to_owned()));
                }
                if let Ok(mut g) = self.verified_dirs.write() {
                    g.extend(dirs);
                }
            }
        }
        let target = parent_abs.join(leaf);
        lstat_ok(&target, must_exist)?;
        if !target.starts_with(&self.root) {
            return Err(EngineError::UnsafePath(rel.to_owned()));
        }
        Ok(target)
    }

    pub fn read_utf8(&self, rel: &str, max_bytes: u64) -> Result<String> {
        let target = self.resolve_existing(rel)?;
        if fs::metadata(&target)?.len() > max_bytes {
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
        if !parent.is_dir() {
            fs::create_dir_all(parent)?;
        }
        let name = dest.file_name().and_then(|n| n.to_str()).unwrap_or("out");
        let tmp = parent.join(format!(".{name}.tmp.{}", std::process::id()));
        fs::write(&tmp, bytes)?;
        fs::rename(&tmp, &dest)?;
        Ok(dest)
    }
}
