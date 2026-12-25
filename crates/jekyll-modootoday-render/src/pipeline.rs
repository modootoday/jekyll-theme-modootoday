use std::fs;
use std::path::{Path, PathBuf};
use std::time::Instant;

use jekyll_modootoday_core::{BuildConfig, BuildIndex, BuildReport, BuildStats, Result, SafeRoot};
use jekyll_modootoday_index::{
    build_index, emit_llms_shards, emit_sitemaps, parse_front_matter, scan_markdown_files,
    GraphPage, LlmsEntry, SitemapEntry,
};
use jekyll_modootoday_markdown::render_with_meta;
use rayon::prelude::*;

use crate::assets::copy_assets;
use crate::cache::DiskCache;
use crate::shell::rel_to_url;
use crate::worker::{process_page, write_buffered, PageOutcome, PageWork, MAX_MD_BYTES};

/// Precomputes `_data/build_index.json` schema v1 directly from a site source directory.
pub fn precompute_site_index(site_dir: impl AsRef<Path>) -> Result<BuildIndex> {
    let safe = SafeRoot::open(site_dir)?;
    let files = scan_markdown_files(safe.path())?;
    let pages: Vec<GraphPage> = files
        .par_iter()
        .filter_map(|f| {
            let raw = safe.read_utf8(&f.rel_path, MAX_MD_BYTES).ok()?;
            let (meta, body) = parse_front_matter(&raw);
            let url = rel_to_url(&f.rel_path, &meta.permalink);
            let rendered = render_with_meta(&f.rel_path, body);
            let title = if meta.title.is_empty() {
                f.rel_path.clone()
            } else {
                meta.title
            };
            Some(GraphPage {
                url,
                title,
                has_twin: true,
                links: rendered.links,
            })
        })
        .collect();
    Ok(build_index(&pages))
}

/// Runs the chunked parallel streaming native build pipeline.
pub fn build_site(cfg: &BuildConfig) -> Result<BuildReport> {
    let start = Instant::now();
    let src = SafeRoot::open(&cfg.source)?;
    fs::create_dir_all(&cfg.destination)?;
    let dst = SafeRoot::open(&cfg.destination)?;
    let cache_dir = cfg
        .cache_dir
        .as_deref()
        .map(PathBuf::from)
        .unwrap_or_else(|| src.path().join(".jekyll-cache/jekyll-theme-modootoday/v1"));
    if cfg.diff_cache {
        if let Ok(m) = fs::symlink_metadata(&cache_dir) {
            if m.file_type().is_symlink() {
                return Err(jekyll_modootoday_core::EngineError::SymlinkRejected(
                    cache_dir.display().to_string(),
                ));
            }
        }
    }
    let mut cache = DiskCache::open(cache_dir, cfg.diff_cache);
    let files = scan_markdown_files(src.path())?;
    let mut works: Vec<PageWork> = Vec::with_capacity(files.len());
    let mut fallback_paths = Vec::new();
    let (mut rendered_pages, mut cached_pages) = (0usize, 0usize);

    for chunk in files.chunks(cfg.chunk_size.max(1)) {
        let processed: Vec<PageOutcome> = chunk
            .par_iter()
            .filter_map(|f| process_page(f, &src, &dst, &cache, cfg))
            .collect();
        for item in processed {
            if item.work.fallback {
                fallback_paths.push(item.work.rel.clone());
            } else if item.work.cached {
                cached_pages += 1;
            } else {
                rendered_pages += 1;
            }
            if let Some(cm) = item.cache_meta {
                cache.insert(item.work.rel.clone(), cm);
            }
            works.push(item.work);
        }
    }
    cache.flush()?;
    let _ = copy_assets(src.path(), dst.path())?;
    let (sm_shards, llms_shards) = emit_outputs(&dst, cfg, &works)?;
    fallback_paths.sort();
    Ok(BuildReport {
        stats: BuildStats {
            total_pages: works.len(),
            rendered_pages,
            cached_pages,
            fallback_pages: fallback_paths.len(),
            sitemap_shards: sm_shards,
            llms_shards,
            elapsed_ms: start.elapsed().as_millis() as u64,
        },
        fallback_paths,
        index_path: dst.path().join("build_index.json").display().to_string(),
    })
}

fn emit_outputs(dst: &SafeRoot, cfg: &BuildConfig, works: &[PageWork]) -> Result<(usize, usize)> {
    let graph: Vec<GraphPage> = works
        .iter()
        .map(|w| GraphPage {
            url: w.url.clone(),
            title: w.title.clone(),
            has_twin: cfg.emit_twins && !w.fallback,
            links: w.links.clone(),
        })
        .collect();
    let index = build_index(&graph);
    dst.write_atomic("build_index.json", &serde_json::to_vec(&index)?)?;

    let sm_entries: Vec<SitemapEntry> = works
        .iter()
        .filter(|w| w.sitemap && !w.fallback)
        .map(|w| SitemapEntry {
            url: w.url.clone(),
            lastmod: w.lastmod.clone(),
        })
        .collect();
    let sm = emit_sitemaps(&cfg.site_url, &sm_entries);
    for (name, xml) in &sm.files {
        write_buffered(dst, name, xml.as_bytes())?;
    }

    let llms_entries: Vec<LlmsEntry> = works
        .iter()
        .filter(|w| !w.fallback)
        .map(|w| LlmsEntry {
            title: w.title.clone(),
            url: w.url.clone(),
            description: w.description.clone(),
            section: w.section.clone(),
        })
        .collect();
    let llms = emit_llms_shards(&cfg.title, &llms_entries, cfg.llms_full_max_pages);
    for (name, txt) in &llms.files {
        write_buffered(dst, name, txt.as_bytes())?;
    }
    Ok((sm.shard_count, llms.shard_count))
}
