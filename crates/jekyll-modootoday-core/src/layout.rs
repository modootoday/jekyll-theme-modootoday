use serde::{Deserialize, Serialize};

use crate::layout_ext::{DetailMeta, HeroImage, MarketingMeta};

/// Action link inside a `home` layout hero header.
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
pub struct HeroAction {
    #[serde(default)]
    pub label: String,
    #[serde(default)]
    pub url: String,
}

/// Optional hero metadata for `_layouts/home.html` parity.
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
pub struct HeroSpec {
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub text: String,
    #[serde(default)]
    pub actions: Vec<HeroAction>,
    #[serde(default)]
    pub image: Option<HeroImage>,
}

/// Card entry inside `_layouts/hub.html` (`ul.mt-dx-cards`).
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
pub struct HubCard {
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub text: String,
    #[serde(default)]
    pub url: String,
    #[serde(default)]
    pub new_window: bool,
}

/// Post summary passed into `home`, `blog`, and `news` layout renderers.
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
pub struct PostSummary {
    #[serde(default)]
    pub url: String,
    #[serde(default)]
    pub title: String,
    #[serde(default)]
    pub excerpt: String,
    #[serde(default)]
    pub date: String,
    #[serde(default)]
    pub featured: bool,
    #[serde(default)]
    pub categories: Vec<String>,
    #[serde(default)]
    pub tags: Vec<String>,
}

/// Card entry inside `_layouts/directory.html` (`ul.mt-dir-grid`).
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct DirectoryItem {
    pub title: String,
    pub text: String,
    pub url: String,
    pub category: String,
    pub role: String,
    pub location: String,
    pub tier: String,
    pub date: String,
    pub tags: Vec<String>,
    pub new_window: bool,
}

/// Release entry inside `_layouts/changelog.html` (`section.mt-dx-release`).
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct ChangelogRelease {
    pub version: String,
    pub date: String,
    pub url: String,
    pub new_window: bool,
    pub added: Vec<String>,
    pub changed: Vec<String>,
    pub fixed: Vec<String>,
    pub removed: Vec<String>,
    pub security: Vec<String>,
}

/// Item entry inside `_layouts/roadmap.html` (`now` / `next` / `later`).
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct RoadmapItem {
    pub title: String,
    pub status: String,
    pub text: String,
    pub url: String,
    pub new_window: bool,
}

/// Optional page-level layout metadata for standalone shell parity (`ABI_VERSION = 1`).
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct PageLayoutMeta {
    pub layout: String,
    pub variant: String,
    pub featured: bool,
    pub hero: Option<HeroSpec>,
    pub cards: Vec<HubCard>,
    pub kicker: String,
    pub list_title: String,
    pub show_excerpts: bool,
    pub per_page: usize,
    pub archive_url: String,
    pub news_sections: Vec<String>,
    pub secondary: Option<usize>,
    pub latest: Option<usize>,
    pub category: String,
    pub tag: String,
    pub archive_by: String,
    pub filter: String,
    pub preset: String,
    pub directory_items: Vec<DirectoryItem>,
    pub releases: Vec<ChangelogRelease>,
    pub roadmap_items: Vec<RoadmapItem>,
    pub marketing: MarketingMeta,
    pub detail: DetailMeta,
}
