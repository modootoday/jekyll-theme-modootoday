#![forbid(unsafe_code)]

//! Chunked parallel streaming pipeline for 5,000–100,000+ page sites.
//! Supports automatic hybrid escape hatch (`fallback_paths`), disk diff cache,
//! buffered HTML + `.md` twin output, sharded `sitemap.xml`, and `llms-<section>.txt`.

pub mod assets;
pub mod cache;
mod digest;
pub mod emit;
pub mod liquid_detect;
pub mod pipeline;
pub mod shell;
pub(crate) mod standalone;
pub mod theme_chrome;
mod theme_nav;
pub mod theme_shell;
mod worker;

pub use liquid_detect::needs_jekyll_fallback;
pub use pipeline::{build_site, precompute_site_index};
