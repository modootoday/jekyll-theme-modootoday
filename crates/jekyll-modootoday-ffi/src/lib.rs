//! Thin `cdylib` FFI adapter exporting the 8 `jekyll_modootoday_*` C-ABI symbols
//! (adr:modootoday/20261225052002). `unsafe` is permitted ONLY in `src/abi.rs`.

pub mod abi;
pub mod envelope;

pub use abi::{
    jekyll_modootoday_abi_version, jekyll_modootoday_audit_site, jekyll_modootoday_build_site,
    jekyll_modootoday_free, jekyll_modootoday_precompute_index, jekyll_modootoday_render_batch,
    jekyll_modootoday_render_markdown, jekyll_modootoday_transform_html, jekyll_modootoday_version,
};
