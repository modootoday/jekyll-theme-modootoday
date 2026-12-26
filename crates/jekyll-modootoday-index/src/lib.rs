#![forbid(unsafe_code)]

//! 100k-capable `u32`-interned site graph, `_data/build_index.json` schema v1 builder,
//! diff-cache key helpers, Sitemaps 0.9 auto-sharded `<sitemapindex>`, and section-sharded
//! `llms-<section>.txt` emitters.

mod crumbs;
pub mod diff_key;
pub mod feeds;
pub mod frontmatter;
pub mod graph;
pub mod llms;
pub mod scan;
pub mod search;
pub mod sitemap;
pub mod vectors;

pub use diff_key::{diff_digest, DiffKey};
pub use feeds::{emit_feeds, FeedEntry, FeedsOutput, MAX_FEED_ENTRIES};
pub use frontmatter::{parse_front_matter, PageMeta};
pub use graph::{build_index, GraphPage};
pub use llms::{emit_llms_shards, LlmsEntry, LlmsOutput};
pub use scan::{scan_markdown_files, ScannedFile};
pub use search::{emit_search_shards, html_to_search_text, SearchEntry, SearchOutput};
pub use sitemap::{emit_sitemaps, SitemapEntry, SitemapOutput, SITEMAP_MAX_URLS};
pub use vectors::{emit_search_vectors_from_refs, VectorDocRef, VectorOutput, VECTOR_DIM};
