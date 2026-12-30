#![forbid(unsafe_code)]

//! Wave-2 L1 HTML component transformer matching `_includes/modootoday/markdown/components.html`
//! (adr:modootoday/20261225070000): GFM alerts, status/tag badges, kbd combos, and figures.

pub mod alerts;
pub mod badges;
pub mod code_annotations;
pub mod code_collapse;
pub mod code_directive;
pub mod code_word;
pub mod figures;
pub mod image_dims;
pub mod kbd;
pub mod runner;

pub use runner::{transform_html, transform_html_json, TransformRequest, TransformResult};
