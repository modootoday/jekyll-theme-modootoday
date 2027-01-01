use std::collections::HashSet;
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
pub(crate) type SnapEntry = (String, u64, u64, u32);

/// Runs `jekyll-modootoday watch`: polls source snapshots and rebuilds incrementally on change.
pub fn cmd_watch(args: &[String]) -> Result<String, (u8, String)> {
    let (flags, args) = take_build_flags(args)?;
    let (once, args) = strip_bool(&args, "--once");
    let (src_opt, args) = take_opt(&args, "--source")?;
    let (dst_opt, args) = take_opt(&args, "--dest")?;
    let (int_opt, pos) = take_opt(&args, "--interval-ms")?;
    let req = |o: Option<String>, i: usize, m: &str| {
        o.or_else(|| pos.get(i).cloned())
            .ok_or_else(|| (2, err_json("invalid_input", m)))
    };
    let source = req(src_opt, 0, "watch requires --source=DIR")?;
    let destination = req(dst_opt, 1, "watch requires --dest=DIR")?;
    let interval_ms = int_opt.map_or(Ok(500u64), |s| {
        s.parse::<u64>()
            .map(|n| n.max(50))
            .map_err(|_| (2, err_json("invalid_input", "invalid --interval-ms")))
    })?;
    let defs = read_site_defaults(Path::new(&source));
    let url = "https://example.com".into();
    let cfg = make_build_cfg(source.clone(), destination.clone(), url, &flags, defs);
    let ta = cfg
        .theme_root
        .as_deref()
        .map(|r| Path::new(r).join("assets"));
    let (sp, dp) = (Path::new(&source), Path::new(&destination));
    let mut prev = snapshot_paths(sp, Some(dp), ta.as_deref());
    let emit = |r| serde_json::to_string(&Envelope::ok(r)).map_err(|e| (1, e.to_string()));
    let json = emit(build_site(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?)?;
    if once {
        return Ok(json);
    }
    let _ = writeln!(std::io::stdout(), "{json}").and_then(|()| std::io::stdout().flush());
    loop {
        std::thread::sleep(Duration::from_millis(interval_ms));
        let next = snapshot_paths(sp, Some(dp), ta.as_deref());
        if next == prev {
            continue;
        }
        prev = next;
        match build_site(&cfg).map(|r| emit(r).ok()) {
            Ok(Some(l)) => {
                let _ = writeln!(std::io::stdout(), "{l}").and_then(|()| std::io::stdout().flush());
            }
            Ok(None) => {}
            Err(e) => {
                let _ = writeln!(std::io::stderr(), "{}", err_json(e.code(), &e.to_string()));
            }
        }
    }
}

/// Returns `true` iff symmetric-diff changed paths are non-empty and all end with `.css`/`.scss`.
pub(crate) fn is_css_only_change(prev: &[SnapEntry], next: &[SnapEntry]) -> bool {
    let p: HashSet<&SnapEntry> = prev.iter().collect();
    let n: HashSet<&SnapEntry> = next.iter().collect();
    let mut diff = p.symmetric_difference(&n);
    let ok = |e: &&SnapEntry| {
        let l = e.0.to_ascii_lowercase();
        l.ends_with(".css") || l.ends_with(".scss")
    };
    diff.next().is_some_and(|first| ok(first) && diff.all(ok))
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
        let ns = entry.file_name().to_string_lossy().into_owned();
        let skip = SKIP.contains(&ns.as_str())
            || skip_canon.is_some_and(|sc| fs::canonicalize(&path).is_ok_and(|c| c == sc));
        if meta.is_dir() && skip {
            continue;
        }
        let rel = if prefix.is_empty() {
            ns
        } else {
            format!("{prefix}/{ns}")
        };
        if meta.is_dir() {
            walk_snap(&path, &rel, skip_canon, out);
        } else if meta.is_file() {
            let (s, n) = meta
                .modified()
                .ok()
                .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                .map_or((0, 0), |d| (d.as_secs(), d.subsec_nanos()));
            out.push((rel, meta.len(), s, n));
        }
    }
}
