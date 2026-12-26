use std::fs;
use std::io::Write;
use std::path::Path;
use std::time::{Duration, UNIX_EPOCH};

use jekyll_modootoday_core::Envelope;
use jekyll_modootoday_render::build_site;

use crate::args::{err_json, strip_bool, take_opt};
use crate::config_read::read_site_defaults;
use crate::flags::{make_build_cfg, take_build_flags};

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
    let (flags, args) = take_build_flags(args)?;
    let (once, args) = strip_bool(&args, "--once");
    let (src_opt, args) = take_opt(&args, "--source")?;
    let (dst_opt, args) = take_opt(&args, "--dest")?;
    let (int_opt, pos) = take_opt(&args, "--interval-ms")?;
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
    let defs = read_site_defaults(Path::new(&source));
    let cfg = make_build_cfg(
        source.clone(),
        destination.clone(),
        "https://example.com".into(),
        &flags,
        defs,
    );
    let ta = cfg
        .theme_root
        .as_deref()
        .map(|r| Path::new(r).join("assets"));
    let mut prev = snapshot_paths(
        Path::new(&source),
        Some(Path::new(&destination)),
        ta.as_deref(),
    );
    let report = build_site(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    let json = serde_json::to_string(&Envelope::ok(report)).map_err(|e| (1, e.to_string()))?;
    if once {
        return Ok(json);
    }
    let _ = writeln!(std::io::stdout(), "{json}").and_then(|()| std::io::stdout().flush());
    loop {
        std::thread::sleep(Duration::from_millis(interval_ms));
        let next = snapshot_paths(
            Path::new(&source),
            Some(Path::new(&destination)),
            ta.as_deref(),
        );
        if next != prev {
            prev = next;
            match build_site(&cfg) {
                Ok(r) => {
                    if let Ok(line) = serde_json::to_string(&Envelope::ok(r)) {
                        let _ = writeln!(std::io::stdout(), "{line}")
                            .and_then(|()| std::io::stdout().flush());
                    }
                }
                Err(e) => {
                    let _ = writeln!(std::io::stderr(), "{}", err_json(e.code(), &e.to_string()));
                }
            }
        }
    }
}

pub(crate) fn snapshot_paths(
    root: &Path,
    skip_dir: Option<&Path>,
    theme_assets: Option<&Path>,
) -> Vec<SnapEntry> {
    let mut out = Vec::new();
    let skip_canon = skip_dir.and_then(|d| fs::canonicalize(d).ok());
    walk_snap(root, "", skip_canon.as_deref(), &mut out);
    if let Some(ta) = theme_assets {
        let same = fs::canonicalize(ta)
            .ok()
            .zip(fs::canonicalize(root.join("assets")).ok())
            .is_some_and(|(a, b)| a == b);
        if !same && ta.is_dir() {
            walk_snap(ta, "__theme_assets", None, &mut out);
        }
    }
    out.sort_by(|a, b| a.0.cmp(&b.0));
    out
}

fn walk_snap(dir: &Path, prefix: &str, skip_canon: Option<&Path>, out: &mut Vec<SnapEntry>) {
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
        let ns = name.to_string_lossy();
        if meta.is_dir()
            && (SKIP.contains(&ns.as_ref())
                || skip_canon.is_some_and(|sc| fs::canonicalize(&path).is_ok_and(|c| c == sc)))
        {
            continue;
        }
        let rel = if prefix.is_empty() {
            ns.into_owned()
        } else {
            format!("{prefix}/{ns}")
        };
        if meta.is_dir() {
            walk_snap(&path, &rel, skip_canon, out);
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
