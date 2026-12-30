mod yaml;

use std::fs;
use std::path::Path;

use self::yaml::{apply_kv, clean_scalar, parse_bool, start_sec};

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
    pub webmcp: Option<bool>,
    pub doc_feedback_repo: Option<String>,
    pub doc_feedback_labels: Vec<String>,
    pub doc_feedback_url: Option<String>,
    pub open_in: Vec<String>,
}

/// Pure-safe minimal reader for top-level site keys and `modootoday.*` defaults.
pub(crate) fn read_site_defaults(source_dir: &Path) -> SiteDefaults {
    let p = source_dir.join("_config.yml");
    let Ok(m) = fs::symlink_metadata(&p) else {
        return SiteDefaults::default();
    };
    if m.file_type().is_symlink() || !m.is_file() || m.len() > MAX_CONFIG_BYTES {
        return SiteDefaults::default();
    }
    fs::read_to_string(&p).map_or_else(|_| SiteDefaults::default(), |s| parse_site_defaults(&s))
}

pub(crate) fn parse_site_defaults(text: &str) -> SiteDefaults {
    let mut o = SiteDefaults::default();
    let (mut in_mt, mut mt_i, mut sec, mut sub_i, mut list) = (false, 0, 0u8, 0, 0u8);
    for raw in text.lines() {
        let line = raw.trim_end_matches('\r');
        let tr = line.trim();
        if tr.is_empty() || tr.starts_with('#') || line.starts_with('\t') {
            continue;
        }
        let ind = line.len() - line.trim_start_matches(' ').len();
        if list != 0 && ind >= sub_i {
            if let Some(s) = tr
                .strip_prefix("- ")
                .map(clean_scalar)
                .filter(|x| !x.is_empty())
            {
                let d = if list == 1 {
                    &mut o.doc_feedback_labels
                } else {
                    &mut o.open_in
                };
                d.push(s);
                continue;
            }
        }
        let Some((k, val)) = tr.split_once(':') else {
            continue;
        };
        let (key, rt, v) = (k.trim(), val.trim(), clean_scalar(val));
        if ind == 0 {
            (in_mt, sec, list) = (false, 0, 0);
            match key {
                "title" if !v.is_empty() => o.title = Some(v),
                "lang" if !v.is_empty() => o.lang = Some(v),
                "baseurl" => o.baseurl = Some(v),
                "modootoday" if v.is_empty() => (in_mt, mt_i) = (true, 0),
                _ => {}
            }
        } else if in_mt {
            mt_i = if mt_i == 0 { ind } else { mt_i };
            if ind == mt_i {
                (sec, list) = (0, 0);
                match key {
                    "preset" if !v.is_empty() => o.preset = Some(v),
                    "code_annotations" => o.code_annotations = parse_bool(&v),
                    "code_line_numbers" => o.code_line_numbers = parse_bool(&v),
                    "webmcp" => o.webmcp = parse_bool(&v),
                    "tabs_sync" => {
                        o.tabs_sync = parse_bool(&v)
                            .map(|b| b.to_string())
                            .or_else(|| (v == "page").then(|| "page".to_owned()))
                    }
                    "subscribe" => (sec, sub_i) = start_sec(&mut o, 1, rt, &v),
                    "doc_feedback" => (sec, sub_i) = start_sec(&mut o, 2, rt, &v),
                    "page_actions" => (sec, sub_i) = start_sec(&mut o, 3, rt, &v),
                    _ => {}
                }
            } else if sec != 0 && ind > mt_i {
                sub_i = if sub_i == 0 { ind } else { sub_i };
                if ind == sub_i {
                    list = apply_kv(&mut o, sec, key, rt, &v);
                }
            }
        }
    }
    o
}
