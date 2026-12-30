use std::collections::HashMap;

use jekyll_modootoday_core::escape_html;

const PRESETS: &[&str] = &["editorial", "product", "stage", "studio", "terminal"];

/// Returns the preset name if it is in the strict allowlist.
pub fn allowlisted_preset(raw: &str) -> Option<&'static str> {
    let norm = raw.trim().to_ascii_lowercase();
    PRESETS.iter().copied().find(|&p| p == norm)
}

/// Minimal navigation entry stored in [`SiteNav`] for sidebar, breadcrumbs, and pagination.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct NavEntry {
    pub url: String,
    pub title: String,
}

pub(crate) struct EscNavEntry {
    pub url: String,
    pub url_esc: String,
    pub title_esc: String,
}

/// Deterministic URL-sorted navigation index built when `BuildConfig.theme_shell` is enabled.
#[derive(Debug, Default, Clone)]
pub struct SiteNav {
    pub(crate) entries: Vec<EscNavEntry>,
    url_pos: HashMap<String, usize>,
}

impl std::fmt::Debug for EscNavEntry {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("EscNavEntry")
            .field("url", &self.url)
            .finish()
    }
}

impl Clone for EscNavEntry {
    fn clone(&self) -> Self {
        Self {
            url: self.url.clone(),
            url_esc: self.url_esc.clone(),
            title_esc: self.title_esc.clone(),
        }
    }
}

impl SiteNav {
    pub fn build(mut raw: Vec<NavEntry>) -> Self {
        raw.sort_by(|a, b| a.url.cmp(&b.url).then_with(|| a.title.cmp(&b.title)));
        raw.dedup_by(|a, b| a.url == b.url);
        let url_pos = raw
            .iter()
            .enumerate()
            .map(|(i, e)| (e.url.clone(), i))
            .collect();
        let entries = raw
            .into_iter()
            .map(|e| EscNavEntry {
                url_esc: escape_html(&e.url),
                title_esc: escape_html(&e.title),
                url: e.url,
            })
            .collect();
        Self { entries, url_pos }
    }

    pub fn pos(&self, url: &str) -> Option<usize> {
        self.url_pos.get(url).copied()
    }
}

pub(crate) fn push_a_esc(out: &mut String, attr: &str, base: &str, url_e: &str, label_e: &str) {
    out.push_str("<a");
    out.push_str(attr);
    out.push_str(" href=\"");
    out.push_str(base);
    out.push_str(url_e);
    out.push_str("\">");
    out.push_str(label_e);
    out.push_str("</a>");
}
