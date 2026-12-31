use jekyll_modootoday_core::hash::keyed_sha256;
use jekyll_modootoday_core::{BuildConfig, Result, SafeRoot, ENGINE_VERSION};
use jekyll_modootoday_index::{parse_front_matter, ScannedFile};

use crate::cache::{CachedPageMeta, DiskCache};
use crate::digest::{output_present, PageOutcome};
use crate::shell::{norm_baseurl, resolve_page_paths, work_from_meta};
use crate::standalone::flush::extract_fm_header;
use crate::standalone::image_dims::ImageDims;
use crate::standalone::worker_render::render_page_body;

pub(crate) const MAX_MD_BYTES: u64 = 4 * 1024 * 1024;

pub(crate) fn process_page(
    f: &ScannedFile,
    src: &SafeRoot,
    dst: &SafeRoot,
    cache: &DiskCache,
    cfg: &BuildConfig,
    dims: &ImageDims,
    force_theme: bool,
) -> Result<Option<PageOutcome>> {
    let base = norm_baseurl(&cfg.baseurl);
    let stat = (f.mtime_secs, f.mtime_nanos, f.size);
    let prev = (!force_theme).then(|| cache.get(&f.rel_path)).flatten();
    let ready = |p: &CachedPageMeta| {
        p.fallback || output_present(dst, &p.url, cfg.emit_twins, cfg.flat_urls)
    };
    let hit = |m: &CachedPageMeta, cm| {
        Ok(Some(PageOutcome {
            work: work_from_meta(&f.rel_path, m, true),
            cache_meta: cm,
            pending: None,
        }))
    };
    if let Some(p) = prev.filter(|p| p.fast_matches(stat, cfg, &base, &dims.digest) && ready(p)) {
        return hit(p, None);
    }
    let raw = src.read_utf8(&f.rel_path, MAX_MD_BYTES)?;
    let bytes = raw.as_bytes();
    if let Some(p) = prev.filter(|p| p.content_matches(bytes, cfg, &base, &dims.digest) && ready(p))
    {
        let mut up = p.clone();
        (up.mtime_secs, up.mtime_nanos) = (f.mtime_secs, f.mtime_nanos);
        return hit(&up.clone(), Some(up));
    }
    let (meta, body) = parse_front_matter(&raw);
    if meta.draft || !meta.published {
        return Ok(None);
    }
    let fm = extract_fm_header(&raw, body);
    let (url, hrel, trel) =
        resolve_page_paths(&f.rel_path, &meta.permalink, cfg.flat_urls, cfg.shard_depth);
    let src_s = if cfg.flat_urls && cfg.shard_depth > 0 {
        &f.rel_path
    } else {
        url.trim_start_matches('/')
    };
    let section = src_s
        .split('/')
        .find(|s| !s.is_empty())
        .unwrap_or("docs")
        .to_owned();
    let lang = if meta.lang.is_empty() {
        &cfg.lang
    } else {
        &meta.lang
    };
    let title = if meta.title.is_empty() {
        url.clone()
    } else {
        meta.title.clone()
    };
    let (sitemap, search) = (meta.sitemap && !meta.noindex, meta.search && !meta.noindex);
    let rendered = render_page_body(
        f, dst, cfg, dims, &meta, body, fm, &url, hrel, trel, &title, lang, &base, search,
    )?;
    let entry = CachedPageMeta {
        engine_version: ENGINE_VERSION.to_owned(),
        mtime_secs: f.mtime_secs,
        mtime_nanos: f.mtime_nanos,
        size: bytes.len() as u64,
        sha256: keyed_sha256(ENGINE_VERSION, bytes),
        url,
        title,
        description: meta.description,
        lastmod: meta.lastmod,
        section,
        lang: lang.to_owned(),
        sitemap,
        search,
        search_text: rendered.search_text,
        headings: rendered.headings,
        links: rendered.links,
        fallback: rendered.fallback,
        emit_twins: cfg.emit_twins,
        flat_urls: cfg.flat_urls,
        shard_depth: cfg.shard_depth.min(2),
        emit_search: cfg.emit_search,
        theme_shell: cfg.theme_shell,
        preset: cfg.preset.clone(),
        baseurl: base,
        site_url: cfg.site_url.clone(),
        image_dims_digest: dims.digest.clone(),
        code_annotations: cfg.code_annotations,
        code_line_numbers: cfg.code_line_numbers,
        layout_digest: crate::standalone::sections::layout_cfg_digest(cfg),
        post: rendered.post,
    };
    let work = work_from_meta(&f.rel_path, &entry, false);
    Ok(Some(PageOutcome {
        work,
        cache_meta: Some(entry),
        pending: rendered.pending,
    }))
}
