use std::fs;
use std::path::Path;
use std::time::Instant;

use jekyll_modootoday_core::{BuildConfig, BuildIndex, BuildReport, BuildStats, Result, SafeRoot};
use jekyll_modootoday_index::{build_index, parse_front_matter, scan_markdown_files, GraphPage};
use jekyll_modootoday_markdown::render_with_meta;
use rayon::prelude::*;

use crate::assets::copy_theme_and_site_assets;
use crate::cache::DiskCache;
use crate::digest::{compute_global_digest, globals_present, PageOutcome, PageWork};
use crate::emit::{write_feeds, write_index, write_llms, write_search, write_sitemaps};
use crate::shell::{rel_to_url, resolve_cache_dir};
use crate::worker::{process_page, MAX_MD_BYTES};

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
            let title = if meta.title.is_empty() {
                f.rel_path.clone()
            } else {
                meta.title
            };
            let links = render_with_meta(&f.rel_path, body).links;
            Some(GraphPage {
                url,
                title,
                has_twin: true,
                links,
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
    let mut cache = DiskCache::open(resolve_cache_dir(&src, cfg)?, cfg.diff_cache);
    let files = scan_markdown_files(src.path())?;
    let mut works: Vec<PageWork> = Vec::with_capacity(files.len());
    let mut pending = Vec::new();
    let (mut fallback_paths, mut rendered_pages, mut cached_pages) = (Vec::new(), 0, 0);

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
            let idx = works.len();
            if let Some(p) = item.pending {
                pending.push((idx, p));
            }
            works.push(item.work);
        }
    }
    if cfg.theme_shell {
        crate::theme_shell::flush_theme_pages(&dst, cfg, &works, &pending)?;
    }
    let tr = cfg.theme_root.as_deref().map(Path::new);
    let _ = copy_theme_and_site_assets(tr, src.path(), dst.path())?;
    let digest = compute_global_digest(cfg, &works);
    let (prev_digest, prev_shards) = cache.global_meta();
    let ok = cfg.diff_cache && globals_present(&dst, cfg, prev_shards) && prev_digest == digest;
    let [sitemap_shards, llms_shards] = if ok {
        prev_shards
    } else {
        let (sm, llms) = emit_outputs(&dst, cfg, &works)?;
        cache.set_global_meta(digest, [sm, llms]);
        [sm, llms]
    };
    cache.flush()?;
    fallback_paths.sort();
    let index_path = dst.path().join("build_index.json").display().to_string();
    let stats = BuildStats {
        total_pages: works.len(),
        rendered_pages,
        cached_pages,
        fallback_pages: fallback_paths.len(),
        sitemap_shards,
        llms_shards,
        elapsed_ms: start.elapsed().as_millis() as u64,
    };
    Ok(BuildReport {
        stats,
        fallback_paths,
        index_path,
    })
}

fn emit_outputs(dst: &SafeRoot, cfg: &BuildConfig, works: &[PageWork]) -> Result<(usize, usize)> {
    let ((idx_res, srch_res), ((sm_res, llms_res), feed_res)) = rayon::join(
        || {
            rayon::join(
                || write_index(dst, cfg, works),
                || {
                    if cfg.emit_search {
                        write_search(dst, cfg, works)
                    } else {
                        Ok(())
                    }
                },
            )
        },
        || {
            rayon::join(
                || {
                    rayon::join(
                        || write_sitemaps(dst, cfg, works),
                        || write_llms(dst, cfg, works),
                    )
                },
                || {
                    if cfg.emit_feeds {
                        write_feeds(dst, cfg, works)
                    } else {
                        Ok(())
                    }
                },
            )
        },
    );
    idx_res?;
    srch_res?;
    feed_res?;
    Ok((sm_res?, llms_res?))
}
