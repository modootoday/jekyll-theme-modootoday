#![forbid(unsafe_code)]

//! Streaming bounded-RSS `rayon` parallel audit over built HTML sites:
//! local link/fragment/asset targets, JSON-LD, Markdown twins, CSS, a11y,
//! `llms*.txt` budgets, content freshness, and SARIF 2.1.0 export.

pub mod extra;
pub mod freshness;
mod html;
pub mod jsonld;
pub mod links;
pub mod runner;
pub mod sarif;
pub mod twins;

pub use extra::{check_a11y, check_css, check_llms_budget, collect_defined_css_vars};
pub use freshness::{check_freshness, check_freshness_at};
pub use runner::{audit_site, audit_site_with_config, AuditConfig};
pub use sarif::render_sarif;
