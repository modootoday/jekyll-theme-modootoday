use std::fs;
use std::io::Write;

use jekyll_modootoday_core::hash::keyed_sha256;
use jekyll_modootoday_core::{BuildConfig, Result, SafeRoot, ENGINE_VERSION};
use jekyll_modootoday_index::{parse_front_matter, ScannedFile};
use jekyll_modootoday_markdown::render_with_meta;

use crate::cache::{CachedPageMeta, DiskCache};
use crate::emit::maybe_transform;
use crate::liquid_detect::needs_jekyll_fallback;
use crate::shell::{
    norm_baseurl, rel_to_url, render_html_shell_with_baseurl, url_to_out_paths_with_mode,
    work_from_meta,
};

pub(crate) const MAX_MD_BYTES: u64 = 4 * 1024 * 1024;

pub(crate) struct PageWork {
    pub rel: String,
    pub url: String,
    pub title: String,
    pub description: String,
    pub lastmod: String,
    pub section: String,
    pub sitemap: bool,
    pub links: Vec<String>,
    pub cached: bool,
    pub fallback: bool,
}

pub(crate) struct PageOutcome {
    pub work: PageWork,
    pub cache_meta: Option<CachedPageMeta>,
}

fn output_present(dst: &SafeRoot, url: &str, emit_twins: bool, flat_urls: bool) -> bool {
    let (html_rel, twin_rel) = url_to_out_paths_with_mode(url, flat_urls);
    dst.path().join(html_rel).is_file() && (!emit_twins || dst.path().join(twin_rel).is_file())
}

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
            });
        }
    }

    let (meta, body) = parse_front_matter(&raw);
    let url = rel_to_url(&f.rel_path, &meta.permalink);
    let section = url
        .trim_start_matches('/')
        .split('/')
        .next()
        .unwrap_or("docs")
        .to_owned();
    let lang = if meta.lang.is_empty() {
        cfg.lang.as_str()
    } else {
        meta.lang.as_str()
    };
    let title = if meta.title.is_empty() {
        url.clone()
    } else {
        meta.title.clone()
    };
    let fallback = needs_jekyll_fallback(&meta.layout, body);
    let links = if fallback {
        Vec::new()
    } else {
        let r = render_with_meta(&f.rel_path, body);
        let body_html = maybe_transform(r.html);
        let (html_rel, twin_rel) = url_to_out_paths_with_mode(&url, cfg.flat_urls);
        let twin_ref = cfg.emit_twins.then_some(twin_rel.as_str());
        let html = render_html_shell_with_baseurl(
            &title,
            &meta.description,
            lang,
            &body_html,
            twin_ref,
            &base,
        );
        write_buffered(dst, &html_rel, html.as_bytes()).ok()?;
        if cfg.emit_twins {
            write_buffered(dst, &twin_rel, raw_bytes).ok()?;
        }
        r.links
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
        sitemap: meta.sitemap,
        links,
        fallback,
        emit_twins: cfg.emit_twins,
        flat_urls: cfg.flat_urls,
        baseurl: base,
    };
    Some(PageOutcome {
        work: work_from_meta(&f.rel_path, &entry, false),
        cache_meta: Some(entry),
    })
}

pub(crate) fn write_buffered(dst: &SafeRoot, rel: &str, bytes: &[u8]) -> Result<()> {
    let target = dst.prepare_output(rel)?;
    if let Some(parent) = target.parent() {
        if !parent.is_dir() {
            fs::create_dir_all(parent)?;
        }
    }
    fs::File::create(target)?.write_all(bytes)?;
    Ok(())
}
