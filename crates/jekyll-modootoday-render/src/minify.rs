//! Safe post-build HTML whitespace minifier preserving verbatim elements.
//! Rejects symlinks and never modifies content inside verbatim HTML/SVG elements.

use std::fs;
use std::path::Path;

use jekyll_modootoday_core::{Result, SafeRoot};

const KEEP_TAGS: [&str; 8] = ["pre", "code", "textarea", "script", "style", "title", "text", "tspan"];
const MAX_HTML_BYTES: u64 = 16 * 1024 * 1024;

fn match_open_tag(bytes: &[u8], pos: usize) -> Option<&'static str> {
    let rest = &bytes[pos + 1..];
    for tag in KEEP_TAGS {
        let tb = tag.as_bytes();
        if rest.len() >= tb.len() && rest[..tb.len()].eq_ignore_ascii_case(tb) {
            let next = rest.get(tb.len()).copied().unwrap_or(b' ');
            if matches!(next, b'>' | b'/' | b' ' | b'\t' | b'\r' | b'\n') {
                return Some(tag);
            }
        }
    }
    None
}

fn find_keep_close(bytes: &[u8], start: usize, tag: &str) -> Option<usize> {
    let tb = tag.as_bytes();
    let mut i = start;
    while i + 2 + tb.len() <= bytes.len() {
        if bytes[i] == b'<' && bytes[i + 1] == b'/' {
            let rest = &bytes[i + 2..];
            if rest.len() >= tb.len() && rest[..tb.len()].eq_ignore_ascii_case(tb) {
                let mut j = tb.len();
                while j < rest.len() && matches!(rest[j], b' ' | b'\t' | b'\r' | b'\n') {
                    j += 1;
                }
                if rest.get(j) == Some(&b'>') {
                    return Some(i + 2 + j + 1);
                }
            }
        }
        i += 1;
    }
    None
}

fn push_compact(out: &mut String, seg: &str, in_ws: &mut bool) {
    for ch in seg.chars() {
        if matches!(ch, ' ' | '\t' | '\r' | '\n') {
            if !*in_ws && !out.is_empty() {
                out.push(' ');
                *in_ws = true;
            }
        } else {
            *in_ws = false;
            out.push(ch);
        }
    }
}

/// Minifies an HTML document while preserving verbatim HTML/SVG elements and stripping comments.
pub fn minify_html(src: &str) -> String {
    let bytes = src.as_bytes();
    let mut out = String::with_capacity(src.len());
    let mut i = 0usize;
    let mut seg_start = 0usize;
    let mut in_ws = false;
    while i < bytes.len() {
        if bytes[i] != b'<' {
            i += 1;
            continue;
        }
        if bytes[i..].starts_with(b"<!--") {
            push_compact(&mut out, &src[seg_start..i], &mut in_ws);
            let after = &bytes[i + 4..];
            let keep = after.starts_with(b"!") || after.starts_with(b"[");
            if let Some(rel) = src[i + 4..].find("-->") {
                let end = i + 4 + rel + 3;
                if keep {
                    out.push_str(&src[i..end]);
                    in_ws = false;
                }
                i = end;
                seg_start = end;
                continue;
            }
            out.push_str(&src[i..]);
            i = bytes.len();
            seg_start = i;
            break;
        }
        if let Some(tag) = match_open_tag(bytes, i) {
            push_compact(&mut out, &src[seg_start..i], &mut in_ws);
            let end = find_keep_close(bytes, i + 1 + tag.len(), tag).unwrap_or(bytes.len());
            out.push_str(&src[i..end]);
            in_ws = false;
            i = end;
            seg_start = end;
            continue;
        }
        i += 1;
    }
    if seg_start < bytes.len() {
        push_compact(&mut out, &src[seg_start..], &mut in_ws);
    }
    let trimmed = out.trim();
    if trimmed.is_empty() {
        String::new()
    } else {
        format!("{trimmed}\n")
    }
}

fn walk_html(root: &SafeRoot, dir: &Path, count: &mut usize) -> Result<()> {
    for entry in fs::read_dir(dir)? {
        let entry = entry?;
        let path = entry.path();
        let meta = fs::symlink_metadata(&path)?;
        if meta.file_type().is_symlink() {
            continue;
        }
        if meta.is_dir() {
            walk_html(root, &path, count)?;
        } else if meta.is_file() && meta.len() <= MAX_HTML_BYTES {
            let ext = path.extension().and_then(|e| e.to_str()).unwrap_or("");
            if ext.eq_ignore_ascii_case("html") || ext.eq_ignore_ascii_case("htm") {
                if let Ok(raw) = fs::read_to_string(&path) {
                    let min = minify_html(&raw);
                    if min.len() < raw.len() {
                        if let Ok(rel) = path.strip_prefix(root.path()) {
                            let rel_s = rel.to_string_lossy().replace('\\', "/");
                            root.write_atomic(&rel_s, min.as_bytes())?;
                            *count += 1;
                        }
                    }
                }
            }
        }
    }
    Ok(())
}

/// Minifies every `.html`/`.htm` file under `dest`, skipping symlinks and files over 16 MiB.
pub fn minify_site_html(dest: &str) -> Result<usize> {
    let root = SafeRoot::open(Path::new(dest))?;
    let mut count = 0usize;
    walk_html(&root, root.path(), &mut count)?;
    Ok(count)
}
