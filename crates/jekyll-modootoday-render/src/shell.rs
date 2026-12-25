use jekyll_modootoday_core::{escape_html, BuildConfig, EngineError, Result, SafeRoot};
use jekyll_modootoday_index::graph::{build_index_from_refs, GraphPageRef};
use jekyll_modootoday_index::llms::{emit_llms_shards_from_refs, LlmsEntryRef};
use jekyll_modootoday_index::sitemap::{emit_sitemaps_from_refs, SitemapEntryRef};

use crate::cache::CachedPageMeta;
use crate::worker::{write_buffered, PageWork};

/// Converts a source relative Markdown path and optional front matter permalink into a site URL.
pub fn rel_to_url(rel_path: &str, permalink: &str) -> String {
    let p = permalink.trim();
    if p.starts_with('/') {
        return p.to_owned();
    }
    let stem = rel_path
        .strip_suffix(".markdown")
        .or_else(|| rel_path.strip_suffix(".md"))
        .unwrap_or(rel_path);
    match stem {
        "index" => "/".to_owned(),
        s => format!("/{}/", s.strip_suffix("/index").unwrap_or(s)),
    }
}

/// Maps a site URL to `(html_rel_path, twin_md_rel_path)` under destination.
pub fn url_to_out_paths(url: &str) -> (String, String) {
    url_to_out_paths_with_mode(url, false)
}

/// Maps a site URL to output paths using directory (`false`) or flat `.html` (`true`) mode.
pub fn url_to_out_paths_with_mode(url: &str, flat_urls: bool) -> (String, String) {
    let clean = url.trim_start_matches('/');
    if clean.is_empty() {
        return ("index.html".to_owned(), "index.md".to_owned());
    }
    if let Some(stem) = clean.strip_suffix(".html") {
        return (clean.to_owned(), format!("{stem}.md"));
    }
    let dir = clean.trim_end_matches('/');
    let ext = if flat_urls { "" } else { "/index" };
    (format!("{dir}{ext}.html"), format!("{dir}{ext}.md"))
}

/// Emits a clean, CSP-safe `md-components v1`-compatible HTML shell for streaming builds.
pub fn render_html_shell(
    title: &str,
    description: &str,
    lang: &str,
    body_html: &str,
    twin_rel: Option<&str>,
) -> String {
    let (t, d) = (escape_html(title), escape_html(description));
    let l = escape_html(if lang.is_empty() { "en" } else { lang });
    let alt = twin_rel.map_or_else(String::new, |r| {
        format!(
            "<link rel=\"alternate\" type=\"text/markdown\" href=\"/{}\">",
            escape_html(r.trim_start_matches('/'))
        )
    });
    let desc = if d.is_empty() {
        String::new()
    } else {
        format!("<meta name=\"description\" content=\"{d}\">")
    };
    format!("<!doctype html><html lang=\"{l}\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>{t}</title>{desc}{alt}</head><body><main class=\"mt-prose\">{body_html}</main></body></html>\n")
}

pub(crate) fn resolve_cache_dir(src: &SafeRoot, cfg: &BuildConfig) -> Result<std::path::PathBuf> {
    let d = cfg.cache_dir.as_deref().map_or_else(
        || src.path().join(".jekyll-cache/jekyll-theme-modootoday/v1"),
        std::path::PathBuf::from,
    );
    if cfg.diff_cache && std::fs::symlink_metadata(&d).is_ok_and(|m| m.file_type().is_symlink()) {
        return Err(EngineError::SymlinkRejected(d.display().to_string()));
    }
    Ok(d)
}

pub(crate) fn work_from_meta(rel: &str, m: &CachedPageMeta, cached: bool) -> PageWork {
    PageWork {
        rel: rel.to_owned(),
        url: m.url.clone(),
        title: m.title.clone(),
        description: m.description.clone(),
        lastmod: m.lastmod.clone(),
        section: m.section.clone(),
        sitemap: m.sitemap,
        links: m.links.clone(),
        cached,
        fallback: m.fallback,
    }
}

pub(crate) fn write_index(dst: &SafeRoot, cfg: &BuildConfig, works: &[PageWork]) -> Result<()> {
    let refs: Vec<_> = works
        .iter()
        .map(|w| GraphPageRef {
            url: &w.url,
            title: &w.title,
            has_twin: cfg.emit_twins && !w.fallback,
            links: &w.links,
        })
        .collect();
    dst.write_atomic(
        "build_index.json",
        &serde_json::to_vec(&build_index_from_refs(&refs))?,
    )?;
    Ok(())
}

pub(crate) fn write_sitemaps(
    dst: &SafeRoot,
    cfg: &BuildConfig,
    works: &[PageWork],
) -> Result<usize> {
    let refs: Vec<_> = works
        .iter()
        .filter(|w| w.sitemap && !w.fallback)
        .map(|w| SitemapEntryRef {
            url: &w.url,
            lastmod: &w.lastmod,
        })
        .collect();
    let sm = emit_sitemaps_from_refs(&cfg.site_url, &refs);
    sm.files
        .iter()
        .try_for_each(|(n, x)| write_buffered(dst, n, x.as_bytes()))?;
    Ok(sm.shard_count)
}

pub(crate) fn write_llms(dst: &SafeRoot, cfg: &BuildConfig, works: &[PageWork]) -> Result<usize> {
    let refs: Vec<_> = works
        .iter()
        .filter(|w| !w.fallback)
        .map(|w| LlmsEntryRef {
            title: &w.title,
            url: &w.url,
            description: &w.description,
            section: &w.section,
        })
        .collect();
    let llms = emit_llms_shards_from_refs(&cfg.title, &refs, cfg.llms_full_max_pages);
    llms.files
        .iter()
        .try_for_each(|(n, t)| write_buffered(dst, n, t.as_bytes()))?;
    Ok(llms.shard_count)
}
