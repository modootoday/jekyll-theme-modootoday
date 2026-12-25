use std::fs;
use std::io::{BufWriter, Write};

use jekyll_modootoday_core::{BuildConfig, Result, SafeRoot};
use jekyll_modootoday_index::{parse_front_matter, ScannedFile};
use jekyll_modootoday_markdown::render_with_meta;

use crate::cache::DiskCache;
use crate::liquid_detect::needs_jekyll_fallback;
use crate::shell::{rel_to_url, render_html_shell, url_to_out_paths};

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

pub(crate) struct CacheWrite {
    pub mtime_secs: u64,
    pub bytes: Vec<u8>,
    pub html: String,
    pub links: Vec<String>,
}

pub(crate) struct PageOutcome {
    pub work: PageWork,
    pub cache_write: Option<CacheWrite>,
}

pub(crate) fn process_page(
    f: &ScannedFile,
    src: &SafeRoot,
    dst: &SafeRoot,
    cache: &DiskCache,
    cfg: &BuildConfig,
) -> Option<PageOutcome> {
    let raw = src.read_utf8(&f.rel_path, MAX_MD_BYTES).ok()?;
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
    if needs_jekyll_fallback(&meta.layout, body) {
        return Some(PageOutcome {
            work: PageWork {
                rel: f.rel_path.clone(),
                url,
                title,
                description: meta.description,
                lastmod: meta.lastmod,
                section,
                sitemap: meta.sitemap,
                links: Vec::new(),
                cached: false,
                fallback: true,
            },
            cache_write: None,
        });
    }
    let raw_bytes = raw.as_bytes();
    let (html, links, cached, cache_write) =
        if let Some((h, l, _)) = cache.lookup(&f.rel_path, f.mtime_secs, raw_bytes) {
            (h, l, true, None)
        } else {
            let r = render_with_meta(&f.rel_path, body);
            let cw = CacheWrite {
                mtime_secs: f.mtime_secs,
                bytes: raw_bytes.to_vec(),
                html: r.html.clone(),
                links: r.links.clone(),
            };
            (r.html, r.links, false, Some(cw))
        };
    let (html_rel, twin_rel) = url_to_out_paths(&url);
    let twin_ref = cfg.emit_twins.then_some(twin_rel.as_str());
    let full_html = render_html_shell(&title, &meta.description, lang, &html, twin_ref);
    let _ = write_buffered(dst, &html_rel, full_html.as_bytes());
    if cfg.emit_twins {
        let _ = write_buffered(dst, &twin_rel, raw_bytes);
    }
    Some(PageOutcome {
        work: PageWork {
            rel: f.rel_path.clone(),
            url,
            title,
            description: meta.description,
            lastmod: meta.lastmod,
            section,
            sitemap: meta.sitemap,
            links,
            cached,
            fallback: false,
        },
        cache_write,
    })
}

pub(crate) fn write_buffered(dst: &SafeRoot, rel: &str, bytes: &[u8]) -> Result<()> {
    let target = dst.prepare_output(rel)?;
    if let Some(parent) = target.parent() {
        fs::create_dir_all(parent)?;
    }
    let file = fs::File::create(target)?;
    let mut writer = BufWriter::with_capacity(64 * 1024, file);
    writer.write_all(bytes)?;
    writer.flush()?;
    Ok(())
}
