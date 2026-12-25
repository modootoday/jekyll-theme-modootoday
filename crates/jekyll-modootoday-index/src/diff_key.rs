use jekyll_modootoday_core::hash::keyed_sha256;
use serde::{Deserialize, Serialize};

/// Fast-path + content-verified differential cache key (`mtime+size` + SHA-256).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct DiffKey {
    pub mtime_secs: u64,
    pub size: u64,
    pub sha256: String,
}

impl DiffKey {
    pub fn compute(engine_version: &str, mtime_secs: u64, bytes: &[u8]) -> Self {
        Self {
            mtime_secs,
            size: bytes.len() as u64,
            sha256: diff_digest(engine_version, bytes),
        }
    }

    pub fn fast_matches(&self, mtime_secs: u64, size: u64) -> bool {
        self.mtime_secs == mtime_secs && self.size == size
    }

    pub fn content_matches(&self, engine_version: &str, bytes: &[u8]) -> bool {
        self.size == bytes.len() as u64 && self.sha256 == diff_digest(engine_version, bytes)
    }
}

pub fn diff_digest(engine_version: &str, bytes: &[u8]) -> String {
    keyed_sha256(engine_version, bytes)
}
