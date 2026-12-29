use std::collections::BTreeMap;
use std::fs;
use std::io::Write;

use jekyll_modootoday_core::{BuildConfig, Result, SafeRoot};
use jekyll_modootoday_index::feeds::{emit_feeds_from_refs, FeedEntryRef};
use jekyll_modootoday_index::graph::{build_index_from_refs, GraphPageRef};
use jekyll_modootoday_index::llms::{emit_llms_shards_with_baseurl, LlmsEntryRef};
use jekyll_modootoday_index::search::{emit_search_shards_from_refs, SearchEntryRef};
use jekyll_modootoday_index::sitemap::{emit_sitemaps_from_refs, SitemapEntryRef};
use jekyll_modootoday_transform::{transform_html, TransformRequest};

use crate::digest::PageWork;
use crate::shell::norm_baseurl;

pub(crate) fn write_buffered(dst: &SafeRoot, rel: &str, bytes: &[u8]) -> Result<()> {
    let target = dst.prepare_output(rel)?;
    if let Some(p) = target.parent().filter(|p| !p.is_dir()) {
        fs::create_dir_all(p)?;
    }
    fs::File::create(target)?.write_all(bytes)?;
    Ok(())
}

pub(crate) fn maybe_transform(
    html: String,
    image_dims: &BTreeMap<String, [u32; 2]>,
    page_url: &str,
    base: &str,
    code_flags: (bool, bool),
) -> String {
    const MARKERS: [&str; 5] = ["[!", "status:", "tag:", "kbd:", "<p><img "];
    let (ca, cl) = code_flags;
    let has_img = !image_dims.is_empty() && html.contains("<img ");
    let has_lines = cl && html.contains("<pre class=\"highlight");
    if !has_img && !has_lines && !MARKERS.iter().any(|m| html.contains(m)) {
        return html;
    }
    // WP2 adds `code_line_numbers` to TransformRequest; coordinator wires it on merge.
    let req = TransformRequest {
        html,
        badges: true,
        kbd: true,
        figure: true,
        code_annotations: ca,
        paper_print: false,
        labels: Default::default(),
        icons: Default::default(),
        image_dims: image_dims.clone(),
        baseurl: base.to_owned(),
        page_url: page_url.to_owned(),
    };
    transform_html(&req).html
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
    let base = format!(
        "{}{}",
        cfg.site_url.trim_end_matches('/'),
        norm_baseurl(&cfg.baseurl)
    );
    let sm = emit_sitemaps_from_refs(&base, &refs);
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
    let llms =
        emit_llms_shards_with_baseurl(&cfg.title, &cfg.baseurl, &refs, cfg.llms_full_max_pages);
    llms.files
        .iter()
        .try_for_each(|(n, t)| write_buffered(dst, n, t.as_bytes()))?;
    Ok(llms.shard_count)
}

pub(crate) fn write_search(dst: &SafeRoot, cfg: &BuildConfig, works: &[PageWork]) -> Result<()> {
    let refs: Vec<_> = works
        .iter()
        .filter(|w| w.search && !w.fallback && !w.title.is_empty())
        .map(|w| SearchEntryRef {
            title: &w.title,
            url: &w.url,
            text: &w.search_text,
            headings: &w.headings,
            lang: &w.lang,
        })
        .collect();
    let out = emit_search_shards_from_refs(&cfg.lang, &cfg.baseurl, &refs);
    out.files
        .iter()
        .try_for_each(|(n, body)| write_buffered(dst, n, body.as_bytes()))
}

pub(crate) fn write_feeds(dst: &SafeRoot, cfg: &BuildConfig, works: &[PageWork]) -> Result<()> {
    let refs: Vec<_> = works
        .iter()
        .filter(|w| w.sitemap && !w.fallback)
        .map(|w| FeedEntryRef {
            title: &w.title,
            url: &w.url,
            summary: &w.description,
            lastmod: &w.lastmod,
        })
        .collect();
    let out = emit_feeds_from_refs(&cfg.site_url, &cfg.baseurl, &cfg.title, &cfg.lang, &refs);
    out.files
        .iter()
        .try_for_each(|(n, body)| write_buffered(dst, n, body.as_bytes()))
}
