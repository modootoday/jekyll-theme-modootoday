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
    pub subscribe_action: Option<String>,
    pub subscribe_method: Option<String>,
    pub subscribe_field: Option<String>,
    pub tabs_sync: Option<String>,
}

/// Pure-safe minimal reader for top-level site keys and `modootoday.*` defaults.
pub(crate) fn read_site_defaults(source_dir: &Path) -> SiteDefaults {
    let path = source_dir.join("_config.yml");
    let Ok(meta) = fs::symlink_metadata(&path) else {
        return SiteDefaults::default();
    };
    if meta.file_type().is_symlink() || !meta.is_file() || meta.len() > MAX_CONFIG_BYTES {
        return SiteDefaults::default();
    }
    fs::read_to_string(&path)
        .map(|s| parse_site_defaults(&s))
        .unwrap_or_default()
}

pub(crate) fn parse_site_defaults(text: &str) -> SiteDefaults {
    let mut out = SiteDefaults::default();
    let (mut in_mt, mut mt_ind, mut in_sub, mut sub_ind) = (false, 0, false, 0);
    for raw in text.lines() {
        let line = raw.trim_end_matches('\r');
        let trimmed = line.trim();
        if trimmed.is_empty() || trimmed.starts_with('#') || line.starts_with('\t') {
            continue;
        }
        let indent = line.len() - line.trim_start_matches(' ').len();
        let Some((k, val)) = trimmed.split_once(':') else {
            continue;
        };
        let (key, rt, v) = (k.trim(), val.trim(), clean_yaml_scalar(val));
        if indent == 0 {
            (in_mt, in_sub) = (false, false);
            match key {
                "title" if !v.is_empty() => out.title = Some(v),
                "lang" if !v.is_empty() => out.lang = Some(v),
                "baseurl" => out.baseurl = Some(v),
                "modootoday" if v.is_empty() => (in_mt, mt_ind) = (true, 0),
                _ => {}
            }
        } else if in_mt {
            if mt_ind == 0 {
                mt_ind = indent;
            }
            if indent == mt_ind {
                in_sub = false;
                match key {
                    "preset" if !v.is_empty() => out.preset = Some(v),
                    "code_annotations" => out.code_annotations = parse_yaml_bool(&v),
                    "code_line_numbers" => out.code_line_numbers = parse_yaml_bool(&v),
                    "tabs_sync" => out.tabs_sync = parse_tabs_sync(&v),
                    "subscribe" if rt.starts_with('{') && rt.ends_with('}') => {
                        parse_sub_inline(&mut out, &rt[1..rt.len() - 1]);
                    }
                    "subscribe" if v.is_empty() => (in_sub, sub_ind) = (true, 0),
                    _ => {}
                }
            } else if in_sub && indent > mt_ind {
                if sub_ind == 0 {
                    sub_ind = indent;
                }
                if indent == sub_ind {
                    apply_sub_kv(&mut out, key, &v);
                }
            }
        }
    }
    out
}

fn parse_sub_inline(out: &mut SiteDefaults, inner: &str) {
    for pair in crate::build_cfg::split_inline_csv(inner) {
        if let Some((sk, sv)) = pair.split_once(':') {
            apply_sub_kv(out, sk.trim(), &clean_yaml_scalar(sv));
        }
    }
}

fn apply_sub_kv(out: &mut SiteDefaults, key: &str, v: &str) {
    if !v.is_empty() {
        match key {
            "action" => out.subscribe_action = Some(v.to_owned()),
            "method" => out.subscribe_method = Some(v.to_owned()),
            "field" => out.subscribe_field = Some(v.to_owned()),
            _ => {}
        }
    }
}

fn parse_tabs_sync(s: &str) -> Option<String> {
    parse_yaml_bool(s)
        .map(|b| b.to_string())
        .or_else(|| (s == "page").then(|| "page".to_owned()))
}

fn parse_yaml_bool(s: &str) -> Option<bool> {
    match s.to_ascii_lowercase().as_str() {
        "true" => Some(true),
        "false" => Some(false),
        _ => None,
    }
}

fn clean_yaml_scalar(raw: &str) -> String {
    let s = raw.trim();
    if let Some(q) = ['"', '\''].into_iter().find(|&q| s.starts_with(q)) {
        return read_quoted(&s[1..], q);
    }
    let end = s
        .char_indices()
        .find(|&(i, c)| c == '#' && i > 0 && s.as_bytes()[i - 1].is_ascii_whitespace())
        .map_or(s.len(), |(i, _)| i);
    s[..end].trim().to_owned()
}

fn read_quoted(after: &str, quote: char) -> String {
    let (mut out, mut esc) = (String::new(), false);
    for ch in after.chars() {
        if esc {
            out.push(ch);
            esc = false;
        } else if quote == '"' && ch == '\\' {
            esc = true;
        } else if ch == quote {
            break;
        } else {
            out.push(ch);
        }
    }
    out
}
