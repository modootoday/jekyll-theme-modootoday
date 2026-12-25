use std::collections::HashMap;
use std::path::{Path, PathBuf};

use jekyll_modootoday_core::hash::keyed_sha256;
use jekyll_modootoday_core::{BuildConfig, Result, ENGINE_VERSION};
use serde::{Deserialize, Serialize};

fn default_true() -> bool {
    true
}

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
    #[serde(default)]
    pub lang: String,
    pub sitemap: bool,
    #[serde(default = "default_true")]
    pub search: bool,
    #[serde(default)]
    pub search_text: String,
    #[serde(default)]
    pub headings: Vec<String>,
    pub links: Vec<String>,
    pub fallback: bool,
    #[serde(default)]
    pub emit_twins: bool,
    #[serde(default)]
    pub flat_urls: bool,
    #[serde(default)]
    pub shard_depth: u8,
    #[serde(default = "default_true")]
    pub emit_search: bool,
    #[serde(default)]
    pub theme_shell: bool,
    #[serde(default)]
    pub preset: String,
    #[serde(default)]
    pub baseurl: String,
}

impl CachedPageMeta {
    fn cfg_ok(&self, cfg: &BuildConfig, base: &str) -> bool {
        self.engine_version == ENGINE_VERSION
            && (self.emit_twins, self.flat_urls) == (cfg.emit_twins, cfg.flat_urls)
            && (self.shard_depth, self.emit_search, self.theme_shell)
                == (cfg.shard_depth.min(2), cfg.emit_search, cfg.theme_shell)
            && self.preset == cfg.preset
            && self.baseurl == base
    }
    pub fn fast_matches(&self, stat: (u64, u32, u64), cfg: &BuildConfig, base: &str) -> bool {
        self.cfg_ok(cfg, base) && (self.mtime_secs, self.mtime_nanos, self.size) == stat
    }
    pub fn content_matches(&self, bytes: &[u8], cfg: &BuildConfig, base: &str) -> bool {
        self.cfg_ok(cfg, base)
            && self.size == bytes.len() as u64
            && self.sha256 == keyed_sha256(ENGINE_VERSION, bytes)
    }
}

#[derive(Debug, Default, Clone, Serialize, Deserialize)]
pub(crate) struct CacheManifest {
    #[serde(default)]
    pub(crate) global_digest: String,
    #[serde(default)]
    pub(crate) shards: [usize; 2],
    pub(crate) pages: HashMap<String, CachedPageMeta>,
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
        crate::digest::write_manifest(&self.dir, &self.manifest)
    }
}

fn read_manifest(path: &Path) -> CacheManifest {
    crate::digest::read_manifest(path)
}
