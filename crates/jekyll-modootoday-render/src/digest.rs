use std::fs;
use std::path::Path;

use jekyll_modootoday_core::{sha256_hex, BuildConfig, EngineError, Result, SafeRoot};

use crate::cache::{CacheManifest, CachedPageMeta};
use crate::shell::{norm_baseurl, url_to_out_paths_with_mode};

pub(crate) struct PageWork {
    pub rel: String,
    pub url: String,
    pub title: String,
    pub description: String,
    pub lastmod: String,
    pub section: String,
    pub lang: String,
    pub sitemap: bool,
    pub search: bool,
    pub search_text: String,
    pub headings: Vec<String>,
    pub links: Vec<String>,
    pub cached: bool,
    pub fallback: bool,
}

pub(crate) struct PendingThemePage {
    pub html_rel: String,
    pub twin_rel: String,
    pub body_html: String,
    pub headings: Vec<(u8, String, String)>,
}

pub(crate) struct PageOutcome {
    pub work: PageWork,
    pub cache_meta: Option<CachedPageMeta>,
    pub pending: Option<PendingThemePage>,
}

pub(crate) fn write_manifest(dir: &Path, manifest: &CacheManifest) -> Result<()> {
    let target = dir.join("manifest.json");
    for p in dir.ancestors().chain(std::iter::once(target.as_path())) {
        if fs::symlink_metadata(p).is_ok_and(|m| m.file_type().is_symlink()) {
            return Err(EngineError::SymlinkRejected(p.display().to_string()));
        }
    }
    fs::create_dir_all(dir)?;
    let tmp = dir.join(format!(".manifest.tmp.{}", std::process::id()));
    fs::write(&tmp, serde_json::to_vec(manifest)?)?;
    #[cfg(windows)]
    if target.exists() {
        let _ = fs::remove_file(&target);
    }
    fs::rename(&tmp, &target)?;
    Ok(())
}

pub(crate) fn read_manifest(path: &Path) -> CacheManifest {
    let Ok(s) = fs::read_to_string(path) else {
        return CacheManifest::default();
    };
    serde_json::from_str(&s)
        .or_else(|_| {
            serde_json::from_str(&s).map(|pages| CacheManifest {
                pages,
                ..Default::default()
            })
        })
        .unwrap_or_default()
}

pub(crate) fn output_present(dst: &SafeRoot, url: &str, emit_twins: bool, flat_urls: bool) -> bool {
    let (h, t) = url_to_out_paths_with_mode(url, flat_urls);
    dst.path().join(h).is_file() && (!emit_twins || dst.path().join(t).is_file())
}

pub(crate) fn search_fields(
    want: bool,
    body_html: &str,
    headings: Vec<jekyll_modootoday_core::RenderedHeading>,
) -> (String, Vec<String>) {
    if !want {
        return (String::new(), Vec::new());
    }
    let st = jekyll_modootoday_index::html_to_search_text(body_html, 300);
    let hs = headings.into_iter().map(|h| h.text).collect();
    (st, hs)
}

pub(crate) fn globals_present(dst: &SafeRoot, cfg: &BuildConfig, prev_shards: [usize; 2]) -> bool {
    let shards_ok =
        (2..=prev_shards[0]).all(|i| dst.path().join(format!("sitemap-{i}.xml")).is_file());
    let feeds_ok = !cfg.emit_feeds
        || ["feed.xml", "feed.json", "robots.txt"]
            .into_iter()
            .all(|n| dst.path().join(n).is_file());
    ["build_index.json", "sitemap.xml", "llms.txt"]
        .into_iter()
        .all(|n| dst.path().join(n).is_file())
        && (!cfg.emit_search || dst.path().join("search.json").is_file())
        && feeds_ok
        && shards_ok
}

pub(crate) fn compute_global_digest(cfg: &BuildConfig, works: &[PageWork]) -> String {
    let mut order: Vec<usize> = (0..works.len()).collect();
    order.sort_by(|&a, &b| (&works[a].url, &works[a].rel).cmp(&(&works[b].url, &works[b].rel)));
    let mut buf = Vec::with_capacity(works.len().saturating_mul(64));
    let push_s = |b: &mut Vec<u8>, s: &str| {
        b.extend_from_slice(&(s.len() as u32).to_le_bytes());
        b.extend_from_slice(s.as_bytes());
    };
    push_s(&mut buf, &cfg.site_url);
    push_s(&mut buf, &norm_baseurl(&cfg.baseurl));
    push_s(&mut buf, &cfg.title);
    push_s(&mut buf, &cfg.lang);
    push_s(&mut buf, &cfg.preset);
    buf.extend_from_slice(&cfg.llms_full_max_pages.to_le_bytes());
    buf.extend_from_slice(&[
        cfg.emit_twins as u8,
        cfg.flat_urls as u8,
        cfg.shard_depth.min(2),
        cfg.emit_search as u8,
        cfg.emit_feeds as u8,
        cfg.theme_shell as u8,
    ]);
    for i in order {
        let w = &works[i];
        for s in [
            &w.url,
            &w.title,
            &w.description,
            &w.lastmod,
            &w.section,
            &w.lang,
        ] {
            push_s(&mut buf, s);
        }
        buf.extend_from_slice(&[w.sitemap as u8, w.search as u8, w.fallback as u8]);
        if cfg.emit_search {
            push_s(&mut buf, &w.search_text);
            buf.extend_from_slice(&(w.headings.len() as u32).to_le_bytes());
            w.headings.iter().for_each(|h| push_s(&mut buf, h));
        }
        buf.extend_from_slice(&(w.links.len() as u32).to_le_bytes());
        w.links.iter().for_each(|l| push_s(&mut buf, l));
    }
    sha256_hex(&buf)
}
