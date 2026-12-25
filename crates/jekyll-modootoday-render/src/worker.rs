use jekyll_modootoday_core::hash::keyed_sha256;
use jekyll_modootoday_core::{BuildConfig, SafeRoot, ENGINE_VERSION};
use jekyll_modootoday_index::{parse_front_matter, ScannedFile};
use jekyll_modootoday_markdown::render_with_meta;

use crate::cache::{CachedPageMeta, DiskCache};
use crate::digest::{output_present, search_fields, PageOutcome, PendingThemePage};
use crate::emit::{maybe_transform, write_buffered};
use crate::liquid_detect::needs_jekyll_fallback;
use crate::shell::{
    norm_baseurl, render_html_shell_with_baseurl, resolve_page_paths, work_from_meta,
};

pub(crate) const MAX_MD_BYTES: u64 = 4 * 1024 * 1024;

pub(crate) fn process_page(
    f: &ScannedFile,
    src: &SafeRoot,
    dst: &SafeRoot,
    cache: &DiskCache,
    cfg: &BuildConfig,
) -> Option<PageOutcome> {
    let base = norm_baseurl(&cfg.baseurl);
    let stat = (f.mtime_secs, f.mtime_nanos, f.size);
    if let Some(prev) = cache.get(&f.rel_path) {
        if prev.fast_matches(stat, cfg, &base)
            && (prev.fallback || output_present(dst, &prev.url, cfg.emit_twins, cfg.flat_urls))
        {
            return Some(PageOutcome {
                work: work_from_meta(&f.rel_path, prev, true),
                cache_meta: None,
                pending: None,
            });
        }
    }
    let raw = src.read_utf8(&f.rel_path, MAX_MD_BYTES).ok()?;
    let raw_bytes = raw.as_bytes();
    if let Some(prev) = cache.get(&f.rel_path) {
        if prev.content_matches(raw_bytes, cfg, &base)
            && (prev.fallback || output_present(dst, &prev.url, cfg.emit_twins, cfg.flat_urls))
        {
            let mut updated = prev.clone();
            (updated.mtime_secs, updated.mtime_nanos) = (f.mtime_secs, f.mtime_nanos);
            return Some(PageOutcome {
                work: work_from_meta(&f.rel_path, &updated, true),
                cache_meta: Some(updated),
                pending: None,
            });
        }
    }
    let (meta, body) = parse_front_matter(&raw);
    let (url, html_rel, twin_rel) =
        resolve_page_paths(&f.rel_path, &meta.permalink, cfg.flat_urls, cfg.shard_depth);
    let sec_src = if cfg.flat_urls && cfg.shard_depth > 0 {
        f.rel_path.as_str()
    } else {
        url.trim_start_matches('/')
    };
    let section = sec_src.split('/').next().unwrap_or("docs").to_owned();
    let lang = if meta.lang.is_empty() {
        cfg.lang.clone()
    } else {
        meta.lang.clone()
    };
    let title = if meta.title.is_empty() {
        url.clone()
    } else {
        meta.title.clone()
    };
    let fallback = needs_jekyll_fallback(&meta.layout, body);
    let (links, search_text, headings, pending) = if fallback {
        (Vec::new(), String::new(), Vec::new(), None)
    } else {
        let r = render_with_meta(&f.rel_path, body);
        let body_html = maybe_transform(r.html);
        if cfg.emit_twins {
            write_buffered(dst, &twin_rel, raw_bytes).ok()?;
        }
        let toc: Vec<(u8, String, String)> = if cfg.theme_shell {
            r.headings
                .iter()
                .filter(|h| h.level == 2 || h.level == 3)
                .map(|h| (h.level, h.id.clone(), h.text.clone()))
                .collect()
        } else {
            Vec::new()
        };
        let (st, hs) = search_fields(cfg.emit_search && meta.search, &body_html, r.headings);
        let pend = if cfg.theme_shell {
            Some(PendingThemePage {
                html_rel,
                twin_rel,
                body_html,
                headings: toc,
            })
        } else {
            let twin_ref = cfg.emit_twins.then_some(twin_rel.as_str());
            let html = render_html_shell_with_baseurl(
                &title,
                &meta.description,
                &lang,
                &body_html,
                twin_ref,
                &base,
            );
            write_buffered(dst, &html_rel, html.as_bytes()).ok()?;
            None
        };
        (r.links, st, hs, pend)
    };
    let entry = CachedPageMeta {
        engine_version: ENGINE_VERSION.to_owned(),
        mtime_secs: f.mtime_secs,
        mtime_nanos: f.mtime_nanos,
        size: raw_bytes.len() as u64,
        sha256: keyed_sha256(ENGINE_VERSION, raw_bytes),
        url,
        title,
        description: meta.description,
        lastmod: meta.lastmod,
        section,
        lang,
        sitemap: meta.sitemap,
        search: meta.search,
        search_text,
        headings,
        links,
        fallback,
        emit_twins: cfg.emit_twins,
        flat_urls: cfg.flat_urls,
        shard_depth: cfg.shard_depth.min(2),
        emit_search: cfg.emit_search,
        theme_shell: cfg.theme_shell,
        preset: cfg.preset.clone(),
        baseurl: base,
    };
    Some(PageOutcome {
        work: work_from_meta(&f.rel_path, &entry, false),
        cache_meta: Some(entry),
        pending,
    })
}
