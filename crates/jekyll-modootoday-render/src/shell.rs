use jekyll_modootoday_core::{escape_html, sha256_hex, BuildConfig, EngineError, Result, SafeRoot};

use crate::cache::CachedPageMeta;
use crate::digest::PageWork;

/// Converts a source relative Markdown path and optional front matter permalink into a site URL.
pub fn rel_to_url(rel_path: &str, permalink: &str) -> String {
    let p = permalink.trim();
    if p.starts_with('/') {
        return p.to_owned();
    }
    let stem = rel_path
        .strip_suffix(".markdown")
        .or_else(|| rel_path.strip_suffix(".md"))
        .unwrap_or(rel_path);
    match stem {
        "index" => "/".to_owned(),
        s => format!("/{}/", s.strip_suffix("/index").unwrap_or(s)),
    }
}

/// Maps a site URL to `(html_rel_path, twin_md_rel_path)` under destination.
pub fn url_to_out_paths(url: &str) -> (String, String) {
    url_to_out_paths_with_mode(url, false)
}

/// Maps a site URL to output paths using directory (`false`) or flat `.html` (`true`) mode.
pub fn url_to_out_paths_with_mode(url: &str, flat_urls: bool) -> (String, String) {
    let clean = url.trim_start_matches('/');
    if clean.is_empty() {
        return ("index.html".to_owned(), "index.md".to_owned());
    }
    if let Some(stem) = clean.strip_suffix(".html") {
        return (clean.to_owned(), format!("{stem}.md"));
    }
    let dir = clean.trim_end_matches('/');
    let ext = if flat_urls { "" } else { "/index" };
    (format!("{dir}{ext}.html"), format!("{dir}{ext}.md"))
}

/// Deterministic SHA-256 hex-prefix directory for flat-URL sharding (`0..=2`).
pub fn shard_prefix(rel_path: &str, depth: u8) -> String {
    let d = depth.min(2);
    if d == 0 {
        return String::new();
    }
    let h = sha256_hex(rel_path.as_bytes());
    if d == 1 {
        format!("{}/", &h[..2])
    } else {
        format!("{}/{}/", &h[..2], &h[2..4])
    }
}

/// Resolves `(url, html_rel, twin_rel)`, applying hex-prefix sharding when `flat_urls && shard_depth > 0`.
pub fn resolve_page_paths(
    rel_path: &str,
    permalink: &str,
    flat_urls: bool,
    shard_depth: u8,
) -> (String, String, String) {
    let base_url = rel_to_url(rel_path, permalink);
    if flat_urls && shard_depth > 0 && base_url != "/" {
        let (h_base, t_base) = url_to_out_paths_with_mode(&base_url, true);
        let pfx = shard_prefix(rel_path, shard_depth);
        let (html_rel, twin_rel) = (format!("{pfx}{h_base}"), format!("{pfx}{t_base}"));
        (format!("/{html_rel}"), html_rel, twin_rel)
    } else {
        let (html_rel, twin_rel) = url_to_out_paths_with_mode(&base_url, flat_urls);
        (base_url, html_rel, twin_rel)
    }
}

/// Normalizes `baseurl` (`"/sub/"` -> `"/sub"`, `"/"` -> `""`).
pub fn norm_baseurl(raw: &str) -> String {
    let t = raw.trim().trim_matches('/');
    if t.is_empty() {
        String::new()
    } else {
        format!("/{t}")
    }
}

/// Emits a clean, CSP-safe `md-components v1`-compatible HTML shell for streaming builds.
pub fn render_html_shell(
    title: &str,
    description: &str,
    lang: &str,
    body_html: &str,
    twin_rel: Option<&str>,
) -> String {
    render_html_shell_with_baseurl(title, description, lang, body_html, twin_rel, "")
}

/// Emits an HTML shell prefixing the markdown twin `<link>` with normalized `baseurl`.
pub fn render_html_shell_with_baseurl(
    title: &str,
    description: &str,
    lang: &str,
    body_html: &str,
    twin_rel: Option<&str>,
    baseurl: &str,
) -> String {
    let (t, d) = (escape_html(title), escape_html(description));
    let l = escape_html(if lang.is_empty() { "en" } else { lang });
    let b = escape_html(&norm_baseurl(baseurl));
    let alt = twin_rel.map_or_else(String::new, |r| {
        format!(
            "<link rel=\"alternate\" type=\"text/markdown\" href=\"{b}/{}\">",
            escape_html(r.trim_start_matches('/'))
        )
    });
    let desc = if d.is_empty() {
        String::new()
    } else {
        format!("<meta name=\"description\" content=\"{d}\">")
    };
    format!("<!doctype html><html lang=\"{l}\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>{t}</title>{desc}{alt}</head><body><main class=\"mt-prose\">{body_html}</main></body></html>\n")
}

pub(crate) fn resolve_cache_dir(src: &SafeRoot, cfg: &BuildConfig) -> Result<std::path::PathBuf> {
    let d = cfg.cache_dir.as_deref().map_or_else(
        || src.path().join(".jekyll-cache/jekyll-theme-modootoday/v1"),
        std::path::PathBuf::from,
    );
    if cfg.diff_cache && std::fs::symlink_metadata(&d).is_ok_and(|m| m.file_type().is_symlink()) {
        return Err(EngineError::SymlinkRejected(d.display().to_string()));
    }
    Ok(d)
}

pub(crate) fn work_from_meta(rel: &str, m: &CachedPageMeta, cached: bool) -> PageWork {
    PageWork {
        rel: rel.to_owned(),
        url: m.url.clone(),
        title: m.title.clone(),
        description: m.description.clone(),
        lastmod: m.lastmod.clone(),
        section: m.section.clone(),
        lang: m.lang.clone(),
        sitemap: m.sitemap,
        search: m.search,
        search_text: m.search_text.clone(),
        headings: m.headings.clone(),
        links: m.links.clone(),
        cached,
        fallback: m.fallback,
        post: m.post.clone(),
    }
}
