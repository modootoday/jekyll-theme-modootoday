use std::fs;
use std::io::Write;
use std::path::Path;
use std::time::{Duration, UNIX_EPOCH};

use jekyll_modootoday_core::{BuildConfig, Envelope};
use jekyll_modootoday_render::build_site;

use crate::args::{err_json, parse_depth, strip_bool, take_opt};
use crate::config_read::read_site_defaults;

const SKIP: &[&str] = &[
    ".git",
    ".jekyll-cache",
    "_site",
    "node_modules",
    "crates",
    "_data",
];

type SnapEntry = (String, u64, u64, u32);

/// Runs `jekyll-modootoday watch`: polls source snapshots and rebuilds incrementally on change.
pub fn cmd_watch(args: &[String]) -> Result<String, (u8, String)> {
    let (flat_urls, args) = strip_bool(args, "--flat-urls");
    let (no_search, args) = strip_bool(&args, "--no-search");
    let (theme_shell, args) = strip_bool(&args, "--theme-shell");
    let (once, args) = strip_bool(&args, "--once");
    let (src_opt, args) = take_opt(&args, "--source");
    let (dst_opt, args) = take_opt(&args, "--dest");
    let (base_opt, args) = take_opt(&args, "--baseurl");
    let (title_opt, args) = take_opt(&args, "--title");
    let (lang_opt, args) = take_opt(&args, "--lang");
    let (preset_opt, args) = take_opt(&args, "--preset");
    let (int_opt, args) = take_opt(&args, "--interval-ms");
    let (depth_opt, pos) = take_opt(&args, "--shard-depth");

    let source = src_opt
        .or_else(|| pos.first().cloned())
        .ok_or_else(|| (2, err_json("invalid_input", "watch requires --source=DIR")))?;
    let destination = dst_opt
        .or_else(|| pos.get(1).cloned())
        .ok_or_else(|| (2, err_json("invalid_input", "watch requires --dest=DIR")))?;
    let interval_ms = match int_opt {
        Some(s) => s
            .parse::<u64>()
            .map_err(|_| (2, err_json("invalid_input", "invalid --interval-ms")))?
            .max(50),
        None => 500,
    };
    let shard_depth = match depth_opt {
        Some(s) => parse_depth(&s)?,
        None => 0,
    };
    let defs = read_site_defaults(Path::new(&source));
    let cfg = BuildConfig {
        source: source.clone(),
        destination,
        site_url: "https://example.com".to_owned(),
        baseurl: base_opt.or(defs.baseurl).unwrap_or_default(),
        title: title_opt
            .or(defs.title)
            .unwrap_or_else(|| "Documentation".to_owned()),
        lang: lang_opt.or(defs.lang).unwrap_or_else(|| "en".to_owned()),
        chunk_size: 2048,
        diff_cache: true,
        emit_twins: true,
        flat_urls,
        shard_depth,
        emit_search: !no_search,
        theme_shell,
        preset: preset_opt.or(defs.preset).unwrap_or_default(),
        cache_dir: None,
        llms_full_max_pages: 2000,
    };

    let mut prev = snapshot(Path::new(&source));
    let report = build_site(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    let json = serde_json::to_string(&Envelope::ok(report)).map_err(|e| (1, e.to_string()))?;
    if once {
        return Ok(json);
    }
    emit_line(&json);
    loop {
        std::thread::sleep(Duration::from_millis(interval_ms));
        let next = snapshot(Path::new(&source));
        if next != prev {
            prev = next;
            match build_site(&cfg) {
                Ok(r) => {
                    if let Ok(line) = serde_json::to_string(&Envelope::ok(r)) {
                        emit_line(&line);
                    }
                }
                Err(e) => {
                    let _ = writeln!(std::io::stderr(), "{}", err_json(e.code(), &e.to_string()));
                }
            }
        }
    }
}

fn emit_line(line: &str) {
    let _ = writeln!(std::io::stdout(), "{line}");
    let _ = std::io::stdout().flush();
}

pub(crate) fn snapshot(root: &Path) -> Vec<SnapEntry> {
    let mut out = Vec::new();
    walk_snap(root, "", &mut out);
    out.sort_by(|a, b| a.0.cmp(&b.0));
    out
}

fn walk_snap(dir: &Path, prefix: &str, out: &mut Vec<SnapEntry>) {
    let Ok(rd) = fs::read_dir(dir) else { return };
    for entry in rd.flatten() {
        let path = entry.path();
        let Ok(meta) = fs::symlink_metadata(&path) else {
            continue;
        };
        if meta.file_type().is_symlink() {
            continue;
        }
        let name = entry.file_name();
        let name_s = name.to_string_lossy();
        if meta.is_dir() && SKIP.contains(&name_s.as_ref()) {
            continue;
        }
        let rel = if prefix.is_empty() {
            name_s.into_owned()
        } else {
            format!("{prefix}/{name_s}")
        };
        if meta.is_dir() {
            walk_snap(&path, &rel, out);
        } else if meta.is_file() {
            let (secs, nanos) = meta
                .modified()
                .ok()
                .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                .map(|d| (d.as_secs(), d.subsec_nanos()))
                .unwrap_or((0, 0));
            out.push((rel, meta.len(), secs, nanos));
        }
    }
}
