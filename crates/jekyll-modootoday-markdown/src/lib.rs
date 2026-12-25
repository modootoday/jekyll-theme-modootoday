#![forbid(unsafe_code)]

//! GFM + Kramdown-compatible Markdown renderer with 1-pass heading/link extraction
//! and `rayon` parallel batch conversion.

pub mod alerts;
pub mod batch;
pub mod code;
pub mod extract;
pub mod footnotes;
pub mod highlight;
pub mod math;
pub mod render;
mod render_helpers;
pub mod slug;

pub use batch::{render_batch, render_batch_json};
pub use render::{render_markdown, render_with_meta};
pub use slug::{slugify, SlugRegistry};
