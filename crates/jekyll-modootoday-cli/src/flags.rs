use std::path::Path;

use jekyll_modootoday_core::BuildConfig;

use crate::args::{parse_depth, strip_bool, take_opt};
use crate::config_read::SiteDefaults;

#[derive(Default)]
pub(crate) struct BuildFlags {
    pub flat_urls: bool,
    pub no_search: bool,
    pub theme_shell: bool,
    pub emit_feeds: bool,
    pub no_feeds: bool,
    pub shard_depth: Option<u8>,
    pub baseurl: Option<String>,
    pub title: Option<String>,
    pub lang: Option<String>,
    pub preset: Option<String>,
    pub theme_root: Option<String>,
}

pub(crate) fn take_build_flags(args: &[String]) -> Result<(BuildFlags, Vec<String>), (u8, String)> {
    let (flat_urls, rest) = strip_bool(args, "--flat-urls");
    let (no_search, rest) = strip_bool(&rest, "--no-search");
    let (theme_shell, rest) = strip_bool(&rest, "--theme-shell");
    let (emit_feeds, rest) = strip_bool(&rest, "--emit-feeds");
    let (no_feeds, rest) = strip_bool(&rest, "--no-feeds");
    let (baseurl, rest) = take_opt(&rest, "--baseurl");
    let (title, rest) = take_opt(&rest, "--title");
    let (lang, rest) = take_opt(&rest, "--lang");
    let (preset, rest) = take_opt(&rest, "--preset");
    let (theme_root, rest) = take_opt(&rest, "--theme-root");
    let (depth_opt, rest) = take_opt(&rest, "--shard-depth");
    let shard_depth = depth_opt.map(|s| parse_depth(&s)).transpose()?;
    Ok((
        BuildFlags {
            flat_urls,
            no_search,
            theme_shell,
            emit_feeds,
            no_feeds,
            shard_depth,
            baseurl,
            title,
            lang,
            preset,
            theme_root,
        },
        rest,
    ))
}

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
    site_url: String,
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
        site_url,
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
        diff_cache: true,
        emit_twins: true,
        flat_urls: f.flat_urls,
        shard_depth: f.shard_depth.unwrap_or(0),
        emit_search: !f.no_search,
        theme_shell: f.theme_shell,
        theme_root,
        emit_feeds: resolve_emit_feeds(f.theme_shell, f.emit_feeds, f.no_feeds),
        preset: f.preset.clone().or(defs.preset).unwrap_or_default(),
        cache_dir: None,
        llms_full_max_pages: 2000,
    }
}

pub(crate) fn apply_flags(cfg: &mut BuildConfig, f: BuildFlags) {
    cfg.flat_urls |= f.flat_urls;
    cfg.theme_shell |= f.theme_shell;
    if f.no_search {
        cfg.emit_search = false;
    }
    if f.no_feeds {
        cfg.emit_feeds = false;
    } else if f.emit_feeds || f.theme_shell {
        cfg.emit_feeds = true;
    }
    if let Some(d) = f.shard_depth {
        cfg.shard_depth = d;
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
    if f.theme_root.is_some() {
        cfg.theme_root = f.theme_root;
    } else if cfg.theme_root.is_none() {
        cfg.theme_root = detect_theme_root(cfg.theme_shell, Path::new(&cfg.source));
    }
}
