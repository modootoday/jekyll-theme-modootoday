use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};

use jekyll_modootoday_core::hash::keyed_sha256;
use jekyll_modootoday_core::{BuildConfig, EngineError, Result, ENGINE_VERSION};
use serde::{Deserialize, Serialize};

/// Compact per-page metadata stored once in `manifest.json` (zero per-page cache files).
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
    #[serde(default)]
    pub flat_urls: bool,
    #[serde(default)]
    pub baseurl: String,
}

impl CachedPageMeta {
    pub fn fast_matches(&self, stat: (u64, u32, u64), cfg: &BuildConfig, base: &str) -> bool {
        self.engine_version == ENGINE_VERSION
            && (self.mtime_secs, self.mtime_nanos, self.size) == stat
            && (self.emit_twins, self.flat_urls) == (cfg.emit_twins, cfg.flat_urls)
            && self.baseurl == base
    }
    pub fn content_matches(&self, bytes: &[u8], cfg: &BuildConfig, base: &str) -> bool {
        self.engine_version == ENGINE_VERSION
            && (self.emit_twins, self.flat_urls) == (cfg.emit_twins, cfg.flat_urls)
            && self.baseurl == base
            && self.size == bytes.len() as u64
            && self.sha256 == keyed_sha256(ENGINE_VERSION, bytes)
    }
}

#[derive(Debug, Default, Clone, Serialize, Deserialize)]
struct CacheManifest {
    #[serde(default)]
    global_digest: String,
    #[serde(default)]
    shards: [usize; 2],
    pages: HashMap<String, CachedPageMeta>,
}

/// Manifest-only differential cache using O(1) `HashMap` lookup.
#[derive(Debug, Clone)]
pub struct DiskCache {
    dir: PathBuf,
    enabled: bool,
    dirty: bool,
    manifest: CacheManifest,
}

impl DiskCache {
    pub fn open(dir: impl AsRef<Path>, enabled: bool) -> Self {
        let dir = dir.as_ref().to_path_buf();
        let manifest = if enabled {
            read_manifest(&dir.join("manifest.json"))
        } else {
            CacheManifest::default()
        };
        Self {
            dir,
            enabled,
            dirty: false,
            manifest,
        }
    }

    pub fn get(&self, rel: &str) -> Option<&CachedPageMeta> {
        self.enabled.then(|| self.manifest.pages.get(rel)).flatten()
    }

    pub fn global_meta(&self) -> (&str, [usize; 2]) {
        if self.enabled {
            (&self.manifest.global_digest, self.manifest.shards)
        } else {
            ("", [0, 0])
        }
    }

    pub fn set_global_meta(&mut self, digest: String, shards: [usize; 2]) {
        if self.enabled && (self.manifest.global_digest != digest || self.manifest.shards != shards)
        {
            (
                self.manifest.global_digest,
                self.manifest.shards,
                self.dirty,
            ) = (digest, shards, true);
        }
    }

    pub fn insert(&mut self, rel: String, meta: CachedPageMeta) {
        if self.enabled {
            self.manifest.pages.insert(rel, meta);
            self.dirty = true;
        }
    }

    pub fn flush(&self) -> Result<()> {
        if !self.enabled || !self.dirty {
            return Ok(());
        }
        let target = self.dir.join("manifest.json");
        for p in [&self.dir, &target] {
            if fs::symlink_metadata(p).is_ok_and(|m| m.file_type().is_symlink()) {
                return Err(EngineError::SymlinkRejected(p.display().to_string()));
            }
        }
        fs::create_dir_all(&self.dir)?;
        let tmp = self
            .dir
            .join(format!(".manifest.tmp.{}", std::process::id()));
        fs::write(&tmp, serde_json::to_vec(&self.manifest)?)?;
        fs::rename(&tmp, &target)?;
        Ok(())
    }
}

fn read_manifest(path: &Path) -> CacheManifest {
    let Ok(s) = fs::read_to_string(path) else {
        return CacheManifest::default();
    };
    serde_json::from_str(&s)
        .or_else(|_| {
            serde_json::from_str(&s).map(|pages| CacheManifest {
                pages,
                ..Default::default()
            })
        })
        .unwrap_or_default()
}
