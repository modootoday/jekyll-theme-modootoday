use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

use jekyll_modootoday_core::hash::keyed_sha256;
use jekyll_modootoday_core::{Result, ENGINE_VERSION};
use serde::{Deserialize, Serialize};

/// Compact per-page metadata stored once in `manifest.json` (zero per-page cache files).
/// On a warm hit (`mtime_secs`, `mtime_nanos`, `size`, and output HTML present), the pipeline
/// skips reading `.md`, re-parsing Markdown, and rewriting unchanged HTML.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CachedPageMeta {
    pub engine_version: String,
    pub mtime_secs: u64,
    #[serde(default)]
    pub mtime_nanos: u32,
    pub size: u64,
    pub sha256: String,
    pub url: String,
    pub title: String,
    pub description: String,
    pub lastmod: String,
    pub section: String,
    pub sitemap: bool,
    pub links: Vec<String>,
    pub fallback: bool,
    #[serde(default)]
    pub emit_twins: bool,
}

impl CachedPageMeta {
    pub fn fast_matches(
        &self,
        mtime_secs: u64,
        mtime_nanos: u32,
        size: u64,
        emit_twins: bool,
    ) -> bool {
        self.engine_version == ENGINE_VERSION
            && self.mtime_secs == mtime_secs
            && self.mtime_nanos == mtime_nanos
            && self.size == size
            && self.emit_twins == emit_twins
    }

    pub fn content_matches(&self, bytes: &[u8], emit_twins: bool) -> bool {
        self.engine_version == ENGINE_VERSION
            && self.emit_twins == emit_twins
            && self.size == bytes.len() as u64
            && self.sha256 == keyed_sha256(ENGINE_VERSION, bytes)
    }
}

/// Manifest-only differential cache under `.jekyll-cache/jekyll-theme-modootoday/v1/`.
#[derive(Debug, Clone)]
pub struct DiskCache {
    dir: PathBuf,
    enabled: bool,
    dirty: bool,
    manifest: BTreeMap<String, CachedPageMeta>,
}

impl DiskCache {
    pub fn open(dir: impl AsRef<Path>, enabled: bool) -> Self {
        let dir = dir.as_ref().to_path_buf();
        let manifest = if enabled {
            fs::read_to_string(dir.join("manifest.json"))
                .ok()
                .and_then(|s| serde_json::from_str(&s).ok())
                .unwrap_or_default()
        } else {
            BTreeMap::new()
        };
        Self {
            dir,
            enabled,
            dirty: false,
            manifest,
        }
    }

    pub fn get(&self, rel: &str) -> Option<&CachedPageMeta> {
        if !self.enabled {
            return None;
        }
        self.manifest.get(rel)
    }

    pub fn insert(&mut self, rel: String, meta: CachedPageMeta) {
        if !self.enabled {
            return;
        }
        self.manifest.insert(rel, meta);
        self.dirty = true;
    }

    pub fn flush(&self) -> Result<()> {
        if !self.enabled || !self.dirty {
            return Ok(());
        }
        if let Ok(m) = fs::symlink_metadata(&self.dir) {
            if m.file_type().is_symlink() {
                return Err(jekyll_modootoday_core::EngineError::SymlinkRejected(
                    self.dir.display().to_string(),
                ));
            }
        }
        fs::create_dir_all(&self.dir)?;
        let target = self.dir.join("manifest.json");
        if let Ok(m) = fs::symlink_metadata(&target) {
            if m.file_type().is_symlink() {
                return Err(jekyll_modootoday_core::EngineError::SymlinkRejected(
                    target.display().to_string(),
                ));
            }
        }
        let tmp = self
            .dir
            .join(format!(".manifest.tmp.{}", std::process::id()));
        fs::write(&tmp, serde_json::to_vec(&self.manifest)?)?;
        fs::rename(&tmp, &target)?;
        Ok(())
    }
}

pub(crate) fn work_from_meta(
    rel: &str,
    m: &CachedPageMeta,
    cached: bool,
) -> crate::worker::PageWork {
    crate::worker::PageWork {
        rel: rel.to_owned(),
        url: m.url.clone(),
        title: m.title.clone(),
        description: m.description.clone(),
        lastmod: m.lastmod.clone(),
        section: m.section.clone(),
        sitemap: m.sitemap,
        links: m.links.clone(),
        cached,
        fallback: m.fallback,
    }
}
