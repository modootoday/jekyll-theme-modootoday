#![forbid(unsafe_code)]

//! Core shared types, errors, UTF-8 JSON envelope helpers, SHA-256 hashing,
//! safe root containment, and `u32` string interning for `jekyll-modootoday`.

pub mod envelope;
pub mod error;
pub mod hash;
pub mod intern;
pub mod layout;
pub mod layout_ext;
pub mod schema;
pub mod security;
pub mod text;

pub const ABI_VERSION: u32 = 1;
pub const ENGINE_VERSION: &str = env!("CARGO_PKG_VERSION");

pub use envelope::{BuildConfig, BuildReport, BuildStats, Envelope, EnvelopeError};
pub use error::{EngineError, Result};
pub use hash::sha256_hex;
pub use intern::StringInterner;
pub use layout::{
    ChangelogRelease, DirectoryItem, HeroAction, HeroSpec, HubCard, PageLayoutMeta, PostSummary,
    RoadmapItem,
};
pub use layout_ext::{
    BrandColor, ContactEntry, ContactForm, DetailLink, DetailMeta, DownloadItem, FeatureItem,
    HeroImage, MarketingMeta, PricingPlan,
};
pub use schema::{
    AuditFinding, AuditReport, BacklinkEntry, BuildIndex, CrumbEntry, MarkdownItem, MarkdownResult,
    RenderedHeading,
};
pub use security::{escape_html, validate_rel_path, SafeRoot};
