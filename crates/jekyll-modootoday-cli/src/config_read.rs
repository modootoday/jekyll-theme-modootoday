use std::fs;
use std::path::Path;

const MAX_CONFIG_BYTES: u64 = 256 * 1024;

/// Subset of `_config.yml` metadata used as defaults when CLI flags are omitted.
#[derive(Debug, Default, Clone, PartialEq, Eq)]
pub(crate) struct SiteDefaults {
    pub title: Option<String>,
    pub lang: Option<String>,
    pub baseurl: Option<String>,
    pub preset: Option<String>,
    pub code_annotations: Option<bool>,
    pub code_line_numbers: Option<bool>,
}

/// Pure-safe minimal reader for top-level `title:`, `lang:`, `baseurl:`, and `modootoday.preset:`.
pub(crate) fn read_site_defaults(source_dir: &Path) -> SiteDefaults {
    let path = source_dir.join("_config.yml");
    let Ok(meta) = fs::symlink_metadata(&path) else {
        return SiteDefaults::default();
    };
    if meta.file_type().is_symlink() || !meta.is_file() || meta.len() > MAX_CONFIG_BYTES {
        return SiteDefaults::default();
    }
    let Ok(text) = fs::read_to_string(&path) else {
        return SiteDefaults::default();
    };
    parse_site_defaults(&text)
}

pub(crate) fn parse_site_defaults(text: &str) -> SiteDefaults {
    let mut out = SiteDefaults::default();
    let mut in_modootoday = false;
    let mut modootoday_indent = 0usize;

    for raw in text.lines() {
        let line = raw.trim_end_matches('\r');
        let trimmed = line.trim();
        if trimmed.is_empty() || trimmed.starts_with('#') {
            continue;
        }
        let indent = line.len() - line.trim_start_matches(' ').len();
        if line.starts_with('\t') {
            continue;
        }
        if indent == 0 {
            in_modootoday = false;
            if let Some((key, val)) = trimmed.split_once(':') {
                let k = key.trim();
                let v = clean_yaml_scalar(val);
                match k {
                    "title" if !v.is_empty() => out.title = Some(v),
                    "lang" if !v.is_empty() => out.lang = Some(v),
                    "baseurl" => out.baseurl = Some(v),
                    "modootoday" if v.is_empty() => {
                        in_modootoday = true;
                        modootoday_indent = 0;
                    }
                    _ => {}
                }
            }
        } else if in_modootoday {
            if modootoday_indent == 0 {
                modootoday_indent = indent;
            }
            if indent == modootoday_indent {
                if let Some((key, val)) = trimmed.split_once(':') {
                    let v = clean_yaml_scalar(val);
                    match key.trim() {
                        "preset" if !v.is_empty() => out.preset = Some(v),
                        "code_annotations" => out.code_annotations = parse_yaml_bool(&v),
                        "code_line_numbers" => out.code_line_numbers = parse_yaml_bool(&v),
                        _ => {}
                    }
                }
            }
        }
    }
    out
}

fn parse_yaml_bool(s: &str) -> Option<bool> {
    if s.eq_ignore_ascii_case("true") {
        Some(true)
    } else if s.eq_ignore_ascii_case("false") {
        Some(false)
    } else {
        None
    }
}

fn clean_yaml_scalar(raw: &str) -> String {
    let s = raw.trim();
    if let Some(after) = s.strip_prefix('"') {
        return read_quoted(after, '"');
    }
    if let Some(after) = s.strip_prefix('\'') {
        return read_quoted(after, '\'');
    }
    // Strip inline `# comment` only when preceded by whitespace.
    let mut end = s.len();
    for (idx, ch) in s.char_indices() {
        if ch == '#' && idx > 0 && s.as_bytes()[idx - 1].is_ascii_whitespace() {
            end = idx;
            break;
        }
    }
    s[..end].trim().to_owned()
}

fn read_quoted(after: &str, quote: char) -> String {
    let mut out = String::new();
    let mut escaped = false;
    for ch in after.chars() {
        if escaped {
            out.push(ch);
            escaped = false;
        } else if quote == '"' && ch == '\\' {
            escaped = true;
        } else if ch == quote {
            break;
        } else {
            out.push(ch);
        }
    }
    out
}
