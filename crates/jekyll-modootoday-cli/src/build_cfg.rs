use std::path::Path;

use jekyll_modootoday_core::BuildConfig;

use crate::config_read::SiteDefaults;
use crate::flags::BuildFlags;

pub(crate) fn resolve_emit_feeds(theme_shell: bool, emit_feeds: bool, no_feeds: bool) -> bool {
    !no_feeds && (emit_feeds || theme_shell)
}

pub(crate) fn detect_theme_root(theme_shell: bool, src: &Path) -> Option<String> {
    if !theme_shell {
        return None;
    }
    let marker = "_includes/modootoday/version.html";
    if src.join(marker).is_file() {
        return Some(src.display().to_string());
    }
    std::env::current_dir()
        .ok()
        .filter(|d| d.join(marker).is_file())
        .map(|d| d.display().to_string())
}

pub(crate) fn make_build_cfg(
    source: String,
    destination: String,
    default_site_url: String,
    f: &BuildFlags,
    defs: SiteDefaults,
) -> BuildConfig {
    let theme_root = f
        .theme_root
        .clone()
        .or_else(|| detect_theme_root(f.theme_shell, Path::new(&source)));
    BuildConfig {
        source,
        destination,
        site_url: f.site_url.clone().unwrap_or(default_site_url),
        baseurl: f.baseurl.clone().or(defs.baseurl).unwrap_or_default(),
        title: f
            .title
            .clone()
            .or(defs.title)
            .unwrap_or_else(|| "Documentation".to_owned()),
        lang: f
            .lang
            .clone()
            .or(defs.lang)
            .unwrap_or_else(|| "en".to_owned()),
        chunk_size: 2048,
        diff_cache: !f.no_diff_cache,
        emit_twins: !f.no_twins,
        flat_urls: f.flat_urls,
        shard_depth: f.shard_depth.unwrap_or(0),
        emit_search: !f.no_search,
        theme_shell: f.theme_shell,
        theme_root,
        css_dir: f.css_dir.clone(),
        emit_feeds: resolve_emit_feeds(f.theme_shell, f.emit_feeds, f.no_feeds),
        emit_vectors: f.emit_vectors,
        preset: f.preset.clone().or(defs.preset).unwrap_or_default(),
        cache_dir: None,
        llms_full_max_pages: 2000,
        code_annotations: defs.code_annotations.unwrap_or(false),
        code_line_numbers: defs.code_line_numbers.unwrap_or(false),
        subscribe_action: defs.subscribe_action,
        subscribe_method: defs.subscribe_method,
        subscribe_field: defs.subscribe_field,
        tabs_sync: defs.tabs_sync,
        webmcp: defs.webmcp.unwrap_or(false),
        doc_feedback_repo: defs.doc_feedback_repo,
        doc_feedback_labels: defs.doc_feedback_labels,
        doc_feedback_url: defs.doc_feedback_url,
        open_in: defs.open_in,
    }
}

pub(crate) fn apply_flags(cfg: &mut BuildConfig, f: BuildFlags) {
    cfg.flat_urls |= f.flat_urls;
    cfg.theme_shell |= f.theme_shell;
    cfg.emit_vectors |= f.emit_vectors;
    if f.no_search {
        cfg.emit_search = false;
    }
    if f.no_twins {
        cfg.emit_twins = false;
    }
    if f.no_diff_cache {
        cfg.diff_cache = false;
    }
    if f.no_feeds {
        cfg.emit_feeds = false;
    } else if f.emit_feeds || f.theme_shell {
        cfg.emit_feeds = true;
    }
    if let Some(d) = f.shard_depth {
        cfg.shard_depth = d;
    }
    if let Some(u) = f.site_url {
        cfg.site_url = u;
    }
    if let Some(b) = f.baseurl {
        cfg.baseurl = b;
    }
    if let Some(t) = f.title {
        cfg.title = t;
    }
    if let Some(l) = f.lang {
        cfg.lang = l;
    }
    if let Some(p) = f.preset {
        cfg.preset = p;
    }
    if f.css_dir.is_some() {
        cfg.css_dir = f.css_dir;
    }
    if f.theme_root.is_some() {
        cfg.theme_root = f.theme_root;
    } else if cfg.theme_root.is_none() {
        cfg.theme_root = detect_theme_root(cfg.theme_shell, Path::new(&cfg.source));
    }
}

pub(crate) fn split_inline_csv(inner: &str) -> Vec<&str> {
    let (mut out, mut start, mut q, mut esc, mut d) = (Vec::new(), 0, None::<char>, false, 0usize);
    for (i, ch) in inner.char_indices() {
        if esc {
            esc = false;
        } else if q == Some('"') && ch == '\\' {
            esc = true;
        } else if q.is_some() {
            q = q.filter(|&c| c != ch);
        } else if matches!(ch, '"' | '\'') {
            q = Some(ch);
        } else if matches!(ch, '[' | '{') {
            d += 1;
        } else if matches!(ch, ']' | '}') {
            d = d.saturating_sub(1);
        } else if ch == ',' && d == 0 {
            out.push(&inner[start..i]);
            start = i + 1;
        }
    }
    out.push(&inner[start..]);
    out
}
