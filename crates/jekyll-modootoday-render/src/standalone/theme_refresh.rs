use std::collections::HashMap;

use jekyll_modootoday_core::{sha256_hex, BuildConfig, Result, SafeRoot};
use jekyll_modootoday_index::ScannedFile;
use rayon::prelude::*;

use crate::cache::DiskCache;
use crate::digest::{PageWork, PendingThemePage};
use crate::emit::{write_feeds, write_index, write_llms, write_search, write_sitemaps};
use crate::standalone::image_dims::ImageDims;
use crate::standalone::pages::write_vectors;
use crate::worker::process_page;

pub(crate) fn compute_nav_digest(works: &[PageWork]) -> String {
    let mut rows: Vec<_> = works.iter().filter(|w| !w.fallback).collect();
    rows.sort_unstable_by(|a, b| a.url.cmp(&b.url).then(a.title.cmp(&b.title)));
    let mut buf = Vec::with_capacity(rows.len().saturating_mul(32));
    let push = |b: &mut Vec<u8>, s: &str| {
        b.extend_from_slice(&(s.len() as u32).to_le_bytes());
        b.extend_from_slice(s.as_bytes());
    };
    for w in rows {
        push(&mut buf, &w.url);
        push(&mut buf, &w.title);
        if let Some(p) = &w.post {
            push(&mut buf, &p.date);
            push(&mut buf, &p.excerpt);
            buf.push(u8::from(p.featured));
            buf.extend_from_slice(&(p.categories.len() as u32).to_le_bytes());
            p.categories.iter().for_each(|s| push(&mut buf, s));
            buf.extend_from_slice(&(p.tags.len() as u32).to_le_bytes());
            p.tags.iter().for_each(|s| push(&mut buf, s));
        }
    }
    sha256_hex(&buf)
}

pub(crate) fn globals_present(
    dst: &SafeRoot,
    cfg: &BuildConfig,
    prev_shards: [usize; 2],
    llms_full: bool,
    shortlinks: &std::collections::BTreeMap<String, String>,
) -> bool {
    let p = dst.path();
    let sl_ok = shortlinks
        .keys()
        .all(|id| p.join(format!("s/{id}/index.html")).is_file());
    let shards_ok = (2..=prev_shards[0]).all(|i| p.join(format!("sitemap-{i}.xml")).is_file());
    let feeds_ok = !cfg.emit_feeds
        || ["feed.xml", "feed.json", "robots.txt"]
            .into_iter()
            .all(|n| p.join(n).is_file());
    let stand_ok =
        !cfg.theme_shell || (p.join("search.html").is_file() && p.join("404.html").is_file());
    ["build_index.json", "sitemap.xml", "llms.txt"]
        .into_iter()
        .all(|n| p.join(n).is_file())
        && (!llms_full || p.join("llms-full.txt").is_file())
        && (!cfg.emit_search || p.join("search.json").is_file())
        && (!cfg.emit_vectors || p.join("search-vec.json").is_file())
        && feeds_ok
        && stand_ok
        && shards_ok
        && sl_ok
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn refresh_stale_theme_pages(
    src: &SafeRoot,
    dst: &SafeRoot,
    cache: &mut DiskCache,
    cfg: &BuildConfig,
    dims: &ImageDims,
    files: &[ScannedFile],
    works: &[PageWork],
    pending: &mut Vec<(usize, PendingThemePage)>,
) -> Result<()> {
    let stale: Vec<usize> = works
        .iter()
        .enumerate()
        .filter(|(_, w)| w.cached && !w.fallback)
        .map(|(i, _)| i)
        .collect();
    let by_rel: HashMap<&str, &ScannedFile> =
        files.iter().map(|f| (f.rel_path.as_str(), f)).collect();
    let rebuilt = stale
        .par_iter()
        .filter_map(|&i| by_rel.get(works[i].rel.as_str()).map(|f| (i, *f)))
        .map(|(i, f)| process_page(f, src, dst, cache, cfg, dims, true).map(|o| (i, o)))
        .collect::<Result<Vec<_>>>()?;
    for (i, opt) in rebuilt {
        if let Some(item) = opt {
            if let Some(p) = item.pending {
                pending.push((i, p));
            }
            if let Some(cm) = item.cache_meta {
                cache.insert(item.work.rel.clone(), cm);
            }
        }
    }
    Ok(())
}

pub(crate) fn emit_outputs(
    dst: &SafeRoot,
    cfg: &BuildConfig,
    works: &[PageWork],
) -> Result<(usize, usize)> {
    let opt = |on: bool, f: fn(&SafeRoot, &BuildConfig, &[PageWork]) -> Result<()>| {
        if on {
            f(dst, cfg, works)
        } else {
            Ok(())
        }
    };
    let s_v = || {
        rayon::join(
            || opt(cfg.emit_search, write_search),
            || opt(cfg.emit_vectors, write_vectors),
        )
    };
    let left = || rayon::join(|| write_index(dst, cfg, works), s_v);
    let sm_ll = || {
        rayon::join(
            || write_sitemaps(dst, cfg, works),
            || write_llms(dst, cfg, works),
        )
    };
    let right = || rayon::join(sm_ll, || opt(cfg.emit_feeds, write_feeds));
    let ((idx_r, (srch_r, vec_r)), ((sm_r, llms_r), feed_r)) = rayon::join(left, right);
    idx_r?;
    srch_r?;
    vec_r?;
    feed_r?;
    Ok((sm_r?, llms_r?))
}
