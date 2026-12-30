use std::collections::BTreeMap;

use jekyll_modootoday_core::hash::keyed_sha256;
use jekyll_modootoday_core::{BuildConfig, RenderedHeading, Result, SafeRoot, ENGINE_VERSION};
use rayon::prelude::*;

use crate::cache::CachedPageMeta;
use crate::digest::{PageWork, PendingThemePage};
use crate::shell::norm_baseurl;
use crate::theme::chrome::{NavEntry, SiteNav};
use crate::theme::{render_theme_shell_with_cfg, ThemePage};

impl CachedPageMeta {
    pub(crate) fn cfg_ok(&self, cfg: &BuildConfig, base: &str, dims_digest: &str) -> bool {
        let lay_d = crate::standalone::sections::layout_cfg_digest(cfg);
        let flags = (cfg.shard_depth.min(2), cfg.emit_search, cfg.theme_shell);
        let code = (cfg.code_annotations, cfg.code_line_numbers);
        self.engine_version == ENGINE_VERSION
            && (self.emit_twins, self.flat_urls) == (cfg.emit_twins, cfg.flat_urls)
            && (self.shard_depth, self.emit_search, self.theme_shell) == flags
            && (self.code_annotations, self.code_line_numbers) == code
            && (self.preset == cfg.preset && self.baseurl == base)
            && (self.image_dims_digest == dims_digest && self.layout_digest == lay_d)
            && (!cfg.theme_shell || self.site_url == cfg.site_url)
    }
    pub fn fast_matches(
        &self,
        stat: (u64, u32, u64),
        cfg: &BuildConfig,
        base: &str,
        dims_digest: &str,
    ) -> bool {
        self.cfg_ok(cfg, base, dims_digest)
            && (self.mtime_secs, self.mtime_nanos, self.size) == stat
    }
    pub fn content_matches(
        &self,
        bytes: &[u8],
        cfg: &BuildConfig,
        base: &str,
        dims_digest: &str,
    ) -> bool {
        self.cfg_ok(cfg, base, dims_digest)
            && self.size == bytes.len() as u64
            && self.sha256 == keyed_sha256(ENGINE_VERSION, bytes)
    }
}

pub(crate) fn render_native_body(
    rel_path: &str,
    page_url: &str,
    body: &str,
    fm_hdr: &str,
    image_dims: &BTreeMap<String, [u32; 2]>,
    base: &str,
    cfg: &BuildConfig,
) -> (String, Vec<String>, Vec<RenderedHeading>) {
    let r = jekyll_modootoday_markdown::render_with_meta(rel_path, body);
    let flags = (cfg.code_annotations, cfg.code_line_numbers);
    let html = crate::emit::maybe_transform(r.html, image_dims, page_url, base, flags);
    let body_html = if fm_hdr.contains("sections:") {
        let ctx = crate::standalone::sections::SectionCtx::from_build_config(cfg, base);
        crate::standalone::pages::render_page_sections_with_ctx(&html, fm_hdr, &ctx)
    } else {
        html
    };
    (body_html, r.links, r.headings)
}

pub(crate) fn extract_fm_header<'a>(raw: &'a str, body: &str) -> &'a str {
    let text = raw.strip_prefix('\u{feff}').unwrap_or(raw);
    let after = text
        .strip_prefix("---\n")
        .or_else(|| text.strip_prefix("---\r\n"));
    after.map_or("", |a| &a[..a.len().saturating_sub(body.len())])
}

pub(crate) fn flush_theme_pages(
    dst: &SafeRoot,
    cfg: &BuildConfig,
    works: &[PageWork],
    pending: &[(usize, PendingThemePage)],
) -> Result<()> {
    if pending.is_empty() {
        return Ok(());
    }
    let nav = SiteNav::build(
        works
            .iter()
            .filter(|w| !w.fallback)
            .map(|w| NavEntry {
                url: w.url.clone(),
                title: w.title.clone(),
            })
            .collect(),
    );
    let base = norm_baseurl(&cfg.baseurl);
    pending.par_iter().try_for_each(|(idx, p)| {
        let w = &works[*idx];
        let page = ThemePage {
            url: &w.url,
            title: &w.title,
            description: &w.description,
            lang: &w.lang,
            body_html: &p.body_html,
            twin_rel: cfg.emit_twins.then_some(p.twin_rel.as_str()),
            headings: &p.headings,
            nav: &nav,
            doc_feedback: p.doc_feedback,
        };
        let html = render_theme_shell_with_cfg(&page, cfg, &base);
        crate::emit::write_buffered(dst, &p.html_rel, html.as_bytes())
    })
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn render_or_pend(
    dst: &SafeRoot,
    cfg: &BuildConfig,
    title: &str,
    desc: &str,
    lang: &str,
    base: &str,
    html_rel: String,
    twin_rel: String,
    body_html: String,
    toc: Vec<(u8, String, String)>,
    doc_feedback: bool,
) -> Result<Option<PendingThemePage>> {
    if cfg.theme_shell {
        Ok(Some(PendingThemePage {
            html_rel,
            twin_rel,
            body_html,
            headings: toc,
            doc_feedback,
        }))
    } else {
        let html = crate::shell::render_html_shell_with_baseurl(
            title,
            desc,
            lang,
            &body_html,
            cfg.emit_twins.then_some(twin_rel.as_str()),
            base,
        );
        crate::emit::write_buffered(dst, &html_rel, html.as_bytes())?;
        Ok(None)
    }
}
