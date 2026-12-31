use std::fs;
use std::path::Path;

use jekyll_modootoday_core::{sha256_hex, BuildConfig, EngineError, Result, SafeRoot};

pub(crate) use crate::cache::CacheManifest;
use crate::cache::CachedPageMeta;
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
    pub post: Option<jekyll_modootoday_core::PostSummary>,
}

pub(crate) struct PendingThemePage {
    pub html_rel: String,
    pub twin_rel: String,
    pub body_html: String,
    pub headings: Vec<(u8, String, String)>,
    pub doc_feedback: bool,
    pub layout_meta: Option<jekyll_modootoday_core::PageLayoutMeta>,
}

pub(crate) struct PageOutcome {
    pub work: PageWork,
    pub cache_meta: Option<CachedPageMeta>,
    pub pending: Option<PendingThemePage>,
}

pub(crate) fn write_manifest(dir: &Path, manifest: &CacheManifest) -> Result<()> {
    let reject = |p: &Path| -> Result<()> {
        if fs::symlink_metadata(p).is_ok_and(|m| m.file_type().is_symlink()) {
            return Err(EngineError::SymlinkRejected(p.display().to_string()));
        }
        Ok(())
    };
    let target = dir.join("manifest.json");
    reject(dir)?;
    reject(&target)?;
    fs::create_dir_all(dir)?;
    let canon = fs::canonicalize(dir)?;
    let final_target = canon.join("manifest.json");
    reject(&final_target)?;
    let tmp = canon.join(format!(".manifest.tmp.{}", std::process::id()));
    fs::write(&tmp, serde_json::to_vec(manifest)?)?;
    #[cfg(windows)]
    if final_target.exists() {
        let _ = fs::remove_file(&final_target);
    }
    fs::rename(&tmp, &final_target)?;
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

pub(crate) fn output_present(dst: &SafeRoot, url: &str, twins: bool, flat: bool) -> bool {
    let (h, t) = url_to_out_paths_with_mode(url, flat);
    dst.path().join(h).is_file() && (!twins || dst.path().join(t).is_file())
}

pub(crate) fn search_fields(
    want: bool,
    html: &str,
    hs: Vec<jekyll_modootoday_core::RenderedHeading>,
) -> (String, Vec<String>) {
    if !want {
        return (String::new(), Vec::new());
    }
    let st = jekyll_modootoday_index::html_to_search_text(html, 300);
    (st, hs.into_iter().map(|h| h.text).collect())
}

pub(crate) fn compute_global_digest(
    cfg: &BuildConfig,
    works: &[PageWork],
    dims_digest: &str,
    shortlinks_digest: &str,
) -> String {
    let mut order: Vec<usize> = (0..works.len()).collect();
    order.sort_by(|&a, &b| (&works[a].url, &works[a].rel).cmp(&(&works[b].url, &works[b].rel)));
    let mut b = Vec::with_capacity(works.len().saturating_mul(64));
    let ps = |b: &mut Vec<u8>, s: &str| {
        b.extend_from_slice(&(s.len() as u32).to_le_bytes());
        b.extend_from_slice(s.as_bytes());
    };
    let base = norm_baseurl(&cfg.baseurl);
    let lay = crate::standalone::sections::layout_cfg_digest(cfg);
    [&*cfg.site_url, &base, &cfg.title, &cfg.lang, &cfg.preset]
        .into_iter()
        .chain([dims_digest, shortlinks_digest, &lay])
        .for_each(|s| ps(&mut b, s));
    b.extend_from_slice(&cfg.llms_full_max_pages.to_le_bytes());
    b.extend_from_slice(&[
        cfg.emit_twins as u8,
        cfg.flat_urls as u8,
        cfg.shard_depth.min(2),
        cfg.emit_search as u8,
        cfg.emit_feeds as u8,
        cfg.emit_vectors as u8,
        cfg.theme_shell as u8,
        cfg.code_annotations as u8,
        cfg.code_line_numbers as u8,
        cfg.webmcp as u8,
    ]);
    for i in order {
        let w = &works[i];
        let wf = [&w.url, &w.title, &w.description, &w.lastmod, &w.section];
        wf.into_iter().chain([&w.lang]).for_each(|x| ps(&mut b, x));
        b.extend_from_slice(&[w.sitemap as u8, w.search as u8, w.fallback as u8]);
        if cfg.emit_search || cfg.emit_vectors {
            ps(&mut b, &w.search_text);
            b.extend_from_slice(&(w.headings.len() as u32).to_le_bytes());
            w.headings.iter().for_each(|h| ps(&mut b, h));
        }
        b.extend_from_slice(&(w.links.len() as u32).to_le_bytes());
        w.links.iter().for_each(|l| ps(&mut b, l));
    }
    sha256_hex(&b)
}
