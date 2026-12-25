#![forbid(unsafe_code)]

//! Streaming bounded-RSS `rayon` parallel audit over built HTML sites:
//! local link/fragment targets, JSON-LD parsing, and Markdown twin checks.

pub mod jsonld;
pub mod links;
pub mod runner;
pub mod twins;

pub use runner::{audit_site, audit_site_with_config, AuditConfig};
