use serde::{Deserialize, Serialize};

use super::HeroAction;

/// Optional media attachment for hero headers and detail covers (`ABI_VERSION = 1`).
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct HeroImage {
    pub path: String,
    pub alt: String,
    pub width: u32,
    pub height: u32,
    pub srcset: String,
}

/// Brand color swatch entry inside `_layouts/brand.html`.
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct BrandColor {
    pub name: String,
    pub hex: String,
}

/// Downloadable asset or release artifact entry (`brand` / `download` layouts).
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct DownloadItem {
    pub label: String,
    pub url: String,
    pub size: String,
    pub checksum: String,
    pub format: String,
    pub new_window: bool,
}

/// Contact channel row inside `_layouts/contact.html`.
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct ContactEntry {
    pub label: String,
    pub value: String,
    pub url: String,
    pub new_window: bool,
}

/// External POST contact form specification inside `_layouts/contact.html`.
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct ContactForm {
    pub action: String,
    pub fields: Vec<String>,
}

/// Feature grid item inside `_layouts/feature.html`.
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct FeatureItem {
    pub title: String,
    pub text: String,
}

/// Pricing tier card inside `_layouts/pricing.html`.
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct PricingPlan {
    pub name: String,
    pub monthly: String,
    pub yearly: String,
    pub text: String,
    pub features: Vec<String>,
    pub cta: Option<HeroAction>,
    pub cta_new_window: bool,
    pub recommended: bool,
}

/// Link item shared by `links`, `project`, and `case-study` layouts.
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct DetailLink {
    pub label: String,
    pub url: String,
    pub new_window: bool,
}

/// Optional marketing-layout metadata (`brand`, `contact`, `download`, `feature`, `links`, `pricing`).
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct MarketingMeta {
    pub actions: Vec<HeroAction>,
    pub colors: Vec<BrandColor>,
    pub assets: Vec<DownloadItem>,
    pub contacts: Vec<ContactEntry>,
    pub form: Option<ContactForm>,
    pub version: String,
    pub date: String,
    pub downloads: Vec<DownloadItem>,
    pub features: Vec<FeatureItem>,
    pub links: Vec<DetailLink>,
    pub avatar: String,
    pub currency: String,
    pub plans: Vec<PricingPlan>,
    pub cta: Option<HeroAction>,
}

/// Optional detail-layout metadata (`detail`, `project`, `case-study`, `job`, `event`, `episode`).
#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(default)]
pub struct DetailMeta {
    pub image: Option<HeroImage>,
    pub client: String,
    pub role: String,
    pub year: String,
    pub stack: Vec<String>,
    pub links: Vec<DetailLink>,
    pub location: String,
    pub employment: Vec<String>,
    pub salary: String,
    pub date: String,
    pub deadline: String,
    pub apply: String,
    pub starts: String,
    pub ends: String,
    pub venue: String,
    pub address: String,
    pub online: String,
    pub price: String,
    pub tickets_url: String,
    pub season: String,
    pub episode: String,
    pub duration: String,
    pub audio: String,
    pub transcript: String,
    pub cta: Option<HeroAction>,
}
