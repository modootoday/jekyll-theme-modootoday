use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

use jekyll_modootoday_core::{Result, ENGINE_VERSION};
use jekyll_modootoday_index::DiffKey;
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
struct CacheEntry {
    key: DiffKey,
    html: String,
    links: Vec<String>,
}

/// Content-addressed disk differential cache under `.jekyll-cache/jekyll-theme-modootoday/v1/`.
#[derive(Debug, Clone)]
pub struct DiskCache {
    dir: PathBuf,
    enabled: bool,
    manifest: BTreeMap<String, DiffKey>,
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
            manifest,
        }
    }

    pub fn lookup(
        &self,
        rel: &str,
        mtime_secs: u64,
        bytes: &[u8],
    ) -> Option<(String, Vec<String>, DiffKey)> {
        if !self.enabled {
            return None;
        }
        let prev = self.manifest.get(rel)?;
        if !prev.fast_matches(mtime_secs, bytes.len() as u64)
            && !prev.content_matches(ENGINE_VERSION, bytes)
        {
            return None;
        }
        let entry_path = self.entry_path(&prev.sha256);
        let raw = fs::read_to_string(entry_path).ok()?;
        let entry: CacheEntry = serde_json::from_str(&raw).ok()?;
        if entry.key.sha256 != prev.sha256 {
            return None;
        }
        Some((entry.html, entry.links, entry.key))
    }

    pub fn store(
        &mut self,
        rel: &str,
        mtime_secs: u64,
        bytes: &[u8],
        html: &str,
        links: &[String],
    ) -> Result<()> {
        if !self.enabled {
            return Ok(());
        }
        let key = DiffKey::compute(ENGINE_VERSION, mtime_secs, bytes);
        let entry_path = self.entry_path(&key.sha256);
        if let Some(parent) = entry_path.parent() {
            fs::create_dir_all(parent)?;
        }
        let payload = CacheEntry {
            key: key.clone(),
            html: html.to_owned(),
            links: links.to_vec(),
        };
        fs::write(entry_path, serde_json::to_vec(&payload)?)?;
        self.manifest.insert(rel.to_owned(), key);
        Ok(())
    }

    pub fn flush(&self) -> Result<()> {
        if !self.enabled {
            return Ok(());
        }
        fs::create_dir_all(&self.dir)?;
        fs::write(
            self.dir.join("manifest.json"),
            serde_json::to_vec(&self.manifest)?,
        )?;
        Ok(())
    }

    fn entry_path(&self, sha256: &str) -> PathBuf {
        let prefix = if sha256.len() >= 2 {
            &sha256[..2]
        } else {
            "00"
        };
        self.dir.join(prefix).join(format!("{sha256}.json"))
    }
}
