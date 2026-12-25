use std::collections::HashSet;
use std::fs;
use std::io::ErrorKind;
use std::path::{Component, Path, PathBuf};
use std::sync::{Arc, RwLock};

use crate::error::{EngineError, Result};

pub const DEFAULT_MAX_FILE_BYTES: u64 = 16 * 1024 * 1024;
const MAX_CACHED_DIRS: usize = 4096;

/// Validates a relative path string against NUL, backslashes, drive/absolute prefixes, and `..`.
pub fn validate_rel_path(rel: &str) -> Result<&str> {
    let clean = rel.trim_start_matches('/');
    let segs_bad = clean.split('/').any(|s| matches!(s, "" | "." | ".."));
    if rel.is_empty() || rel.contains(['\0', '\\']) || clean.is_empty() || segs_bad {
        return Err(EngineError::UnsafePath(rel.to_owned()));
    }
    Ok(clean)
}

pub use crate::text::escape_html;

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
        let verified_dirs = Arc::new(RwLock::new(HashSet::from([root.clone()])));
        Ok(Self {
            root,
            verified_dirs,
        })
    }
    pub fn path(&self) -> &Path {
        &self.root
    }
    pub fn cached_dir_count(&self) -> usize {
        self.verified_dirs.read().map(|g| g.len()).unwrap_or(0)
    }
    pub fn resolve_existing(&self, rel: &str) -> Result<PathBuf> {
        Ok(self.check_target(rel, true)?.0)
    }
    pub fn prepare_output(&self, rel: &str) -> Result<PathBuf> {
        Ok(self.check_target(rel, false)?.0)
    }
    fn is_cached(&self, p: &Path) -> bool {
        self.verified_dirs.read().is_ok_and(|g| g.contains(p))
    }
    fn verify_parents(&self, parent_rel: &Path, rel: &str, must_exist: bool) -> Result<()> {
        let (mut cur, mut dirs) = (self.root.clone(), Vec::new());
        for comp in parent_rel.components() {
            let Component::Normal(seg) = comp else {
                return Err(EngineError::UnsafePath(rel.to_owned()));
            };
            cur.push(seg);
            if self.is_cached(&cur) {
                continue;
            }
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
                if g.len() < MAX_CACHED_DIRS {
                    g.extend(dirs);
                }
            }
        }
        Ok(())
    }
    fn check_target(&self, rel: &str, must_exist: bool) -> Result<(PathBuf, Option<fs::Metadata>)> {
        let bad = || EngineError::UnsafePath(rel.to_owned());
        let rel_path = Path::new(validate_rel_path(rel)?);
        let parent_rel = rel_path.parent().unwrap_or_else(|| Path::new(""));
        let leaf = rel_path.file_name().ok_or_else(bad)?;
        let parent_abs = self.root.join(parent_rel);
        if !self.is_cached(&parent_abs) {
            self.verify_parents(parent_rel, rel, must_exist)?;
        }
        let target = parent_abs.join(leaf);
        let meta = lstat_ok(&target, must_exist)?;
        if !target.starts_with(&self.root) {
            return Err(bad());
        }
        Ok((target, meta))
    }
    pub fn read_utf8(&self, rel: &str, max_bytes: u64) -> Result<String> {
        let (target, meta) = self.check_target(rel, true)?;
        let len = meta.map_or_else(|| fs::metadata(&target).map(|m| m.len()), |m| Ok(m.len()))?;
        if len > max_bytes {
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
        #[cfg(windows)]
        if dest.exists() {
            let _ = fs::remove_file(&dest);
        }
        fs::rename(&tmp, &dest)?;
        Ok(dest)
    }
}
