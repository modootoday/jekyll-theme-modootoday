use std::fs;
use std::path::Path;

use super::studio_diag::StudioDiagnostic;
use super::studio_lint_rules::lint_markdown;

const MAX_SCAN_FILES: usize = 5000;
const MAX_SCAN_BYTES: u64 = 2 * 1024 * 1024;
const SKIP_DIRS: &[&str] = &["_site", ".git", "node_modules", "target", "vendor"];

/// Walks markdown files under `root` (skipping symlinks, dot dirs, and `dst_canon`).
pub(crate) fn walk_source_lints(
    root: &Path,
    dir: &Path,
    dst_canon: Option<&Path>,
    scanned: &mut usize,
    out: &mut Vec<StudioDiagnostic>,
) {
    if *scanned >= MAX_SCAN_FILES {
        return;
    }
    let Ok(rd) = fs::read_dir(dir) else { return };
    for entry in rd.flatten() {
        if *scanned >= MAX_SCAN_FILES {
            break;
        }
        let path = entry.path();
        let Ok(meta) = fs::symlink_metadata(&path) else {
            continue;
        };
        if meta.file_type().is_symlink() {
            continue;
        }
        let ns = entry.file_name().to_string_lossy().into_owned();
        if meta.is_dir() {
            if SKIP_DIRS.contains(&ns.as_str()) || ns.starts_with('.') {
                continue;
            }
            if let (Some(dc), Ok(pc)) = (dst_canon, fs::canonicalize(&path)) {
                if pc == dc {
                    continue;
                }
            }
            walk_source_lints(root, &path, dst_canon, scanned, out);
        } else if meta.is_file() && meta.len() <= MAX_SCAN_BYTES {
            let ext = path.extension().and_then(|e| e.to_str()).unwrap_or("");
            if ext.eq_ignore_ascii_case("md") || ext.eq_ignore_ascii_case("markdown") {
                *scanned += 1;
                let rel = path
                    .strip_prefix(root)
                    .unwrap_or(&path)
                    .to_string_lossy()
                    .replace('\\', "/");
                if let Ok(text) = fs::read_to_string(&path) {
                    lint_markdown(&rel, &text, out);
                }
            }
        }
    }
}

pub(crate) fn has_dyn_hero_key(line: &str) -> bool {
    let mut s = line;
    while let Some(pos) = s.find(':') {
        let key = s[..pos]
            .rsplit(|c: char| c.is_whitespace() || matches!(c, '{' | '}' | ',' | '[' | ']'))
            .next()
            .unwrap_or("")
            .trim_matches(['"', '\'', '-']);
        if matches!(key, "visual" | "c" | "script" | "bleed" | "chrome") {
            return true;
        }
        s = &s[pos + 1..];
    }
    false
}

pub(crate) fn strip_inline_code(line: &str) -> String {
    let (mut out, mut ticks, bytes, mut i) =
        (String::with_capacity(line.len()), 0, line.as_bytes(), 0);
    while i < bytes.len() {
        if bytes[i] == b'`' {
            let n = bytes[i..].iter().take_while(|&&b| b == b'`').count();
            ticks = match ticks {
                0 => n,
                k if k == n => 0,
                k => k,
            };
            i += n;
            continue;
        }
        if ticks == 0 {
            if let Some(ch) = line[i..].chars().next() {
                out.push(ch);
            }
        }
        i += line[i..].chars().next().map_or(1, char::len_utf8);
    }
    out
}

pub(crate) fn has_unsafe_md_link(clean: &str) -> bool {
    let lower = clean.to_ascii_lowercase();
    let mut rest = lower.as_str();
    while let Some(p) = rest.find("](") {
        let target = rest[p + 2..].trim_start();
        if target.starts_with("javascript:")
            || target.starts_with("vbscript:")
            || target.starts_with("data:")
        {
            return true;
        }
        rest = &rest[p + 2..];
    }
    false
}
