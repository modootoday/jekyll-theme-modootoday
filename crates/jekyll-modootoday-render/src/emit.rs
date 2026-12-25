use jekyll_modootoday_core::{BuildConfig, Result, SafeRoot};
use jekyll_modootoday_index::graph::{build_index_from_refs, GraphPageRef};
use jekyll_modootoday_index::llms::{emit_llms_shards_with_baseurl, LlmsEntryRef};
use jekyll_modootoday_index::sitemap::{emit_sitemaps_from_refs, SitemapEntryRef};
use jekyll_modootoday_transform::{transform_html, TransformRequest};

use crate::shell::norm_baseurl;
use crate::worker::{write_buffered, PageWork};

pub(crate) fn maybe_transform(html: String) -> String {
    const MARKERS: [&str; 5] = ["[!", "status:", "tag:", "kbd:", "<p><img "];
    if !MARKERS.iter().any(|m| html.contains(m)) {
        return html;
    }
    let req = TransformRequest {
        html,
        badges: true,
        kbd: true,
        figure: true,
        paper_print: false,
        labels: Default::default(),
        icons: Default::default(),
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
