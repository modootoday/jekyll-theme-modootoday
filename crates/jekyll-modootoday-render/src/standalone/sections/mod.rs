mod core;
mod extra;
mod layout;
mod parse;
mod showcase;

use jekyll_modootoday_core::{sha256_hex, BuildConfig};

pub use self::core::{
    render_from_front_matter, render_from_front_matter_with_ctx, render_sections,
    render_sections_with_ctx,
};
pub use self::parse::parse_sections_yaml;
pub(crate) use self::parse::sections_are_native;

/// Parsed entry from a page's front matter `sections:` list.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct SectionSpec {
    pub component: Option<String>,
    pub name: Option<String>,
    pub cols: Option<u8>,
    pub exclusive: Option<String>,
    pub badge: Option<String>,
    pub collapse: bool,
    pub open: bool,
    pub recommended: Option<usize>,
    pub group: Option<String>,
    pub side: Option<String>,
    pub ratio: Option<String>,
    pub visual: Option<String>,
    pub chrome: Option<String>,
}

/// Site-level options consumed by static `c:` section renderers (`install`, `subscribe`, `tabs`).
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct SectionCtx {
    pub lang: String,
    pub baseurl: String,
    pub subscribe_action: Option<String>,
    pub subscribe_method: Option<String>,
    pub subscribe_field: Option<String>,
    pub tabs_sync: Option<String>,
    pub webmcp: bool,
}

impl SectionCtx {
    /// Builds a section render context from `BuildConfig` and normalized `baseurl`.
    /// Standalone CLI leaves `webmcp: false` (Jekyll emits WebMCP attrs when `modootoday.webmcp: true`).
    pub fn from_build_config(cfg: &BuildConfig, base: &str) -> Self {
        Self {
            lang: cfg.lang.clone(),
            baseurl: base.to_owned(),
            subscribe_action: cfg.subscribe_action.clone(),
            subscribe_method: cfg.subscribe_method.clone(),
            subscribe_field: cfg.subscribe_field.clone(),
            tabs_sync: cfg.tabs_sync.clone(),
            webmcp: false,
        }
    }
}

/// Returns a length-prefixed SHA-256 digest of section layout/form config fields.
pub(crate) fn layout_cfg_digest(cfg: &BuildConfig) -> String {
    let mut buf = Vec::with_capacity(64);
    for opt in [
        cfg.subscribe_action.as_deref(),
        cfg.subscribe_method.as_deref(),
        cfg.subscribe_field.as_deref(),
        cfg.tabs_sync.as_deref(),
    ] {
        match opt {
            Some(s) => {
                buf.push(1);
                buf.extend_from_slice(&(s.len() as u32).to_le_bytes());
                buf.extend_from_slice(s.as_bytes());
            }
            None => buf.push(0),
        }
    }
    sha256_hex(&buf)
}

/// Validates a static form HTTPS endpoint matching `lib/modootoday/check/page/forms/endpoints.rb`.
pub(crate) fn valid_https_endpoint(url: &str) -> bool {
    if url.is_empty() || url.chars().any(|c| c.is_whitespace() || c.is_control()) {
        return false;
    }
    let Some(after) = url.strip_prefix("https://") else {
        return false;
    };
    let authority = after.split(['/', '?', '#']).next().unwrap_or("");
    if authority.is_empty() || authority.contains(['@', '\\']) {
        return false;
    }
    let host = match authority.split_once(':') {
        Some((h, p))
            if p.bytes().all(|b| b.is_ascii_digit()) && p.parse::<u16>().is_ok_and(|n| n > 0) =>
        {
            h
        }
        Some(_) => return false,
        None => authority,
    };
    !host.is_empty()
        && host.split('.').all(|lbl| {
            let b = lbl.as_bytes();
            !b.is_empty()
                && b[0].is_ascii_alphanumeric()
                && b[b.len() - 1].is_ascii_alphanumeric()
                && b.iter().all(|c| c.is_ascii_alphanumeric() || *c == b'-')
        })
}

/// Returns `true` when a `c:` component is rendered natively with Liquid parity.
pub fn is_supported_component(c: &str) -> bool {
    matches!(c, "callout" | "cards" | "features" | "steps" | "faq")
        || extra::is_extra_component(c)
        || showcase::is_showcase_component(c)
        || layout::is_layout_component(c)
}
