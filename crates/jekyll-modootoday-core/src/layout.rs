use serde::{Deserialize, Serialize};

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

/// Optional page-level layout metadata for standalone shell parity (`ABI_VERSION = 1`).
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
pub struct PageLayoutMeta {
    #[serde(default)]
    pub layout: String,
    #[serde(default)]
    pub variant: String,
    #[serde(default)]
    pub featured: bool,
    #[serde(default)]
    pub hero: Option<HeroSpec>,
    #[serde(default)]
    pub cards: Vec<HubCard>,
    #[serde(default)]
    pub kicker: String,
    #[serde(default)]
    pub list_title: String,
    #[serde(default)]
    pub show_excerpts: bool,
    #[serde(default)]
    pub per_page: usize,
    #[serde(default)]
    pub archive_url: String,
    #[serde(default)]
    pub news_sections: Vec<String>,
    #[serde(default)]
    pub secondary: Option<usize>,
    #[serde(default)]
    pub latest: Option<usize>,
    #[serde(default)]
    pub category: String,
    #[serde(default)]
    pub tag: String,
}
