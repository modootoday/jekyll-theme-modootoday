use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct BuildConfig {
    pub source: String,
    pub destination: String,
    #[serde(default = "default_site_url")]
    pub site_url: String,
    #[serde(default)]
    pub baseurl: String,
    #[serde(default = "default_title")]
    pub title: String,
    #[serde(default = "default_lang")]
    pub lang: String,
    #[serde(default = "default_chunk_size")]
    pub chunk_size: usize,
    #[serde(default = "default_true")]
    pub diff_cache: bool,
    #[serde(default = "default_true")]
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
    pub theme_root: Option<String>,
    #[serde(default)]
    pub css_dir: Option<String>,
    #[serde(default)]
    pub emit_feeds: bool,
    #[serde(default)]
    pub emit_vectors: bool,
    #[serde(default)]
    pub preset: String,
    #[serde(default)]
    pub cache_dir: Option<String>,
    #[serde(default = "default_llms_full_limit")]
    pub llms_full_max_pages: usize,
    #[serde(default)]
    pub code_annotations: bool,
    #[serde(default)]
    pub code_line_numbers: bool,
    #[serde(default)]
    pub subscribe_action: Option<String>,
    #[serde(default)]
    pub subscribe_method: Option<String>,
    #[serde(default)]
    pub subscribe_field: Option<String>,
    #[serde(default)]
    pub tabs_sync: Option<String>,
    #[serde(default)]
    pub webmcp: bool,
    #[serde(default)]
    pub doc_feedback_repo: Option<String>,
    #[serde(default)]
    pub doc_feedback_labels: Vec<String>,
    #[serde(default)]
    pub doc_feedback_url: Option<String>,
    #[serde(default)]
    pub open_in: Vec<String>,
}

fn default_site_url() -> String {
    "https://example.com".to_owned()
}
fn default_title() -> String {
    "Documentation".to_owned()
}
fn default_lang() -> String {
    "en".to_owned()
}
fn default_chunk_size() -> usize {
    2048
}
fn default_true() -> bool {
    true
}
fn default_llms_full_limit() -> usize {
    2000
}

#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
pub struct BuildStats {
    pub total_pages: usize,
    pub rendered_pages: usize,
    pub cached_pages: usize,
    pub fallback_pages: usize,
    pub sitemap_shards: usize,
    pub llms_shards: usize,
    pub elapsed_ms: u64,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct BuildReport {
    pub stats: BuildStats,
    pub fallback_paths: Vec<String>,
    pub index_path: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct EnvelopeError {
    pub code: String,
    pub message: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct Envelope<T> {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub data: Option<T>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<EnvelopeError>,
}

impl<T> Envelope<T> {
    pub fn ok(data: T) -> Self {
        Self {
            ok: true,
            data: Some(data),
            error: None,
        }
    }

    pub fn err(code: impl Into<String>, message: impl Into<String>) -> Self {
        Self {
            ok: false,
            data: None,
            error: Some(EnvelopeError {
                code: code.into(),
                message: message.into(),
            }),
        }
    }
}
