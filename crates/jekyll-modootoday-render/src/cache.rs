use std::collections::HashMap;
use std::path::{Path, PathBuf};

use jekyll_modootoday_core::Result;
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
    #[serde(default)]
    pub site_url: String,
    #[serde(default)]
    pub image_dims_digest: String,
    #[serde(default)]
    pub code_annotations: bool,
    #[serde(default)]
    pub code_line_numbers: bool,
    #[serde(default)]
    pub layout_digest: String,
    #[serde(default)]
    pub post: Option<jekyll_modootoday_core::PostSummary>,
}

#[derive(Debug, Default, Clone, Serialize, Deserialize)]
pub(crate) struct CacheManifest {
    #[serde(default)]
    pub(crate) global_digest: String,
    #[serde(default)]
    pub(crate) nav_digest: String,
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
            crate::digest::read_manifest(&dir.join("manifest.json"))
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
    pub fn nav_digest(&self) -> &str {
        if self.enabled {
            &self.manifest.nav_digest
        } else {
            ""
        }
    }
    pub fn set_nav_digest(&mut self, d: String) {
        if self.enabled && self.manifest.nav_digest != d {
            (self.manifest.nav_digest, self.dirty) = (d, true);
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
        if self.enabled && self.dirty {
            crate::digest::write_manifest(&self.dir, &self.manifest)
        } else {
            Ok(())
        }
    }
}
