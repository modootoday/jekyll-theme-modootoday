use jekyll_modootoday_core::{BuildConfig, PostSummary, Result, SafeRoot};
use jekyll_modootoday_index::{PageMeta, ScannedFile};

use crate::digest::{search_fields, PendingThemePage};
use crate::emit::write_buffered;
use crate::liquid_detect::{has_dynamic_front_matter_for, needs_jekyll_fallback_for};
use crate::standalone::flush::{render_native_body, render_or_pend};
use crate::standalone::image_dims::ImageDims;
use crate::theme::layouts::post::{maybe_layout_meta, parse_post_summary};

pub(crate) struct RenderedBody {
    pub(crate) fallback: bool,
    pub(crate) post: Option<PostSummary>,
    pub(crate) links: Vec<String>,
    pub(crate) search_text: String,
    pub(crate) headings: Vec<String>,
    pub(crate) pending: Option<PendingThemePage>,
}

#[allow(clippy::too_many_arguments)]
pub(crate) fn render_page_body(
    f: &ScannedFile,
    dst: &SafeRoot,
    cfg: &BuildConfig,
    dims: &ImageDims,
    meta: &PageMeta,
    body: &str,
    fm: &str,
    url: &str,
    html_rel: String,
    twin_rel: String,
    title: &str,
    lang: &str,
    base: &str,
    search: bool,
) -> Result<RenderedBody> {
    let fallback = needs_jekyll_fallback_for(&meta.layout, body, cfg.theme_shell)
        || has_dynamic_front_matter_for(fm, &meta.layout, cfg.theme_shell);
    let post = (cfg.theme_shell && !fallback)
        .then(|| {
            parse_post_summary(
                &f.rel_path,
                url,
                title,
                &meta.description,
                &meta.lastmod,
                fm,
                &meta.layout,
            )
        })
        .flatten();
    if fallback {
        return Ok(RenderedBody {
            fallback: true,
            post,
            links: Vec::new(),
            search_text: String::new(),
            headings: Vec::new(),
            pending: None,
        });
    }
    let (body_html, links, r_headings) =
        render_native_body(&f.rel_path, url, body, fm, &dims.map, base, cfg);
    if cfg.emit_twins {
        write_buffered(dst, &twin_rel, body.as_bytes())?;
    }
    let headings_toc = if cfg.theme_shell {
        r_headings
            .iter()
            .filter(|h| h.level == 2 || h.level == 3)
            .map(|h| (h.level, h.id.clone(), h.text.clone()))
            .collect()
    } else {
        Vec::new()
    };
    let (search_text, headings) = search_fields(cfg.emit_search && search, &body_html, r_headings);
    let doc_feedback = meta
        .fields
        .get("doc_feedback")
        .is_none_or(|s| !s.trim().eq_ignore_ascii_case("false"));
    let layout_meta = maybe_layout_meta(fm, &meta.layout, cfg.theme_shell);
    let item = PendingThemePage {
        html_rel,
        twin_rel,
        body_html,
        headings: headings_toc,
        doc_feedback,
        layout_meta,
    };
    let pending = render_or_pend(dst, cfg, title, &meta.description, lang, base, item)?;
    Ok(RenderedBody {
        fallback: false,
        post,
        links,
        search_text,
        headings,
        pending,
    })
}
