use std::{collections::BTreeMap, fs, io::ErrorKind};

use jekyll_modootoday_core::{escape_html, sha256_hex, BuildConfig, EngineError, Result, SafeRoot};

use crate::emit::write_buffered;
use crate::shell::norm_baseurl;
use crate::standalone::image_dims::parse_yaml_scalar;
use crate::standalone::pages::dir_attr;

pub(crate) const SHORTLINKS_REL: &str = "_data/shortlinks.yml";
const MAX_SHORTLINKS_BYTES: u64 = 4 * 1024 * 1024;
const MOVED: &str = "This page has moved.";

#[derive(Debug, Clone, Default)]
pub(crate) struct Shortlinks {
    pub entries: BTreeMap<String, String>,
    pub digest: String,
}

fn err_in(m: &str) -> EngineError {
    EngineError::InvalidInput(m.into())
}
fn has_ctrl(s: &str) -> bool {
    s.bytes().any(|b| b < 0x20 || b == 0x7f)
}

/// Loads optional `_data/shortlinks.yml` from `src`, rejecting symlinks and unsafe entries.
pub(crate) fn load_shortlinks(src: &SafeRoot) -> Result<Shortlinks> {
    for rel in ["_data", SHORTLINKS_REL] {
        match fs::symlink_metadata(src.path().join(rel)) {
            Ok(m) if m.file_type().is_symlink() => {
                return Err(EngineError::SymlinkRejected(SHORTLINKS_REL.into()));
            }
            Ok(m) if rel == "_data" && !m.is_dir() => return Ok(Shortlinks::default()),
            Err(e) if e.kind() == ErrorKind::NotFound => return Ok(Shortlinks::default()),
            Err(e) => return Err(e.into()),
            Ok(_) => {}
        }
    }
    let entries = parse_shortlinks_yaml(&src.read_utf8(SHORTLINKS_REL, MAX_SHORTLINKS_BYTES)?)?;
    Ok(Shortlinks {
        digest: digest_shortlinks(&entries),
        entries,
    })
}

/// Parses and validates `"/target/": "/s/<id>/"` entries matching `Shortlinks.format_yaml`.
pub(crate) fn parse_shortlinks_yaml(yaml: &str) -> Result<BTreeMap<String, String>> {
    let mut entries = BTreeMap::new();
    for raw in yaml.lines() {
        let line = raw.trim();
        if line.is_empty() || line.starts_with('#') || line == "{}" {
            continue;
        }
        let (target, rest) = parse_yaml_scalar(line, true).ok_or_else(|| err_in(line))?;
        let (val, tail) =
            parse_yaml_scalar(rest.trim_start(), false).ok_or_else(|| err_in(line))?;
        let tail = tail.trim_start();
        if !tail.is_empty() && !tail.starts_with('#') {
            return Err(err_in(line));
        }
        validate_target(&target)?;
        let id = parse_short_id(&val)?;
        if entries
            .insert(id.clone(), target.clone())
            .is_some_and(|p| p != target)
        {
            return Err(err_in(&format!("duplicate shortlink id '{id}'")));
        }
    }
    Ok(entries)
}

/// Stable SHA-256 hex digest over sorted `(id, target)` pairs (`""` when empty).
pub(crate) fn digest_shortlinks(entries: &BTreeMap<String, String>) -> String {
    if entries.is_empty() {
        return String::new();
    }
    let mut buf = Vec::with_capacity(entries.len().saturating_mul(32));
    for (id, t) in entries {
        for s in [id.as_str(), t.as_str()] {
            buf.extend_from_slice(&(s.len() as u32).to_le_bytes());
            buf.extend_from_slice(s.as_bytes());
        }
    }
    sha256_hex(&buf)
}

/// Renders a deterministic `/s/<id>/index.html` stub matching `_layouts/redirect.html`.
pub(crate) fn render_redirect_html(cfg: &BuildConfig, target: &str) -> String {
    let rl = cfg.lang.trim();
    let lang = if matches!(rl, "" | "all") { "en" } else { rl };
    let to = format!("{}{target}", norm_baseurl(&cfg.baseurl));
    let root = cfg.site_url.trim().trim_end_matches('/');
    let abs = if root.is_empty() {
        &to
    } else {
        &format!("{root}{to}")
    };
    let (l, dir, t, a) = (
        escape_html(lang),
        dir_attr(lang),
        escape_html(&to),
        escape_html(abs),
    );
    format!(
        "<!doctype html>\n<html lang=\"{l}\"{dir}>\n<head>\n<meta charset=\"utf-8\">\n\
         <meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n\
         <title>{MOVED}</title>\n<meta name=\"robots\" content=\"noindex\">\n\
         <link rel=\"canonical\" href=\"{a}\">\n<meta http-equiv=\"refresh\" content=\"0; url={t}\">\n\
         </head>\n<body>\n<p>{MOVED} <a href=\"{t}\">Continue to the new page</a></p>\n</body>\n</html>"
    )
}

/// Emits static `/s/<id>/index.html` redirect stubs through `SafeRoot`.
pub(crate) fn write_shortlinks(dst: &SafeRoot, cfg: &BuildConfig, sl: &Shortlinks) -> Result<()> {
    sl.entries.iter().try_for_each(|(id, target)| {
        let html = render_redirect_html(cfg, target);
        write_buffered(dst, &format!("s/{id}/index.html"), html.as_bytes())
    })
}

fn validate_target(t: &str) -> Result<()> {
    let path = t.split(['?', '#']).next().unwrap_or(t);
    let bad = t.is_empty()
        || !t.starts_with('/')
        || t.starts_with("//")
        || has_ctrl(t)
        || t.contains('\\')
        || path.to_ascii_lowercase().contains("%2e%2e")
        || path.split('/').any(|s| s == "..");
    (!bad)
        .then_some(())
        .ok_or_else(|| EngineError::UnsafePath(format!("unsafe target: {t:?}")))
}

fn parse_short_id(v: &str) -> Result<String> {
    if has_ctrl(v) || v.starts_with("//") || v.contains('\\') {
        return Err(EngineError::UnsafePath(v.into()));
    }
    let Some(id) = v.strip_prefix("/s/").and_then(|s| s.strip_suffix('/')) else {
        return Err(err_in(v));
    };
    let ok = (2..=32).contains(&id.len())
        && id.as_bytes()[0] != b'-'
        && id
            .bytes()
            .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == b'-');
    ok.then(|| id.to_owned()).ok_or_else(|| err_in(id))
}
