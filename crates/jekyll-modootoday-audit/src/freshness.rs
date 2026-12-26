use std::fs;
use std::path::Path;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::{AuditFinding, Result, SafeRoot};

const SKIP_DIRS: &[&str] = &["versions", "_site", "vendor", ".git", "node_modules"];
const SKIP_LAYOUTS: &[&str] = &["redirect", "twin", "error"];
const MAX_DOC_BYTES: u64 = 4 * 1024 * 1024;

/// Checks `.md`/`.html` `last_modified_at` dates against `max_days` using the current UTC date.
pub fn check_freshness(src_or_site: impl AsRef<Path>, max_days: u64) -> Result<Vec<AuditFinding>> {
    let today = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| (d.as_secs() / 86_400) as i64)
        .unwrap_or(0);
    check_freshness_days(src_or_site, max_days, today)
}

/// Deterministic freshness check against an explicit UTC date (`today_ymd` as `YYYY-MM-DD`).
pub fn check_freshness_at(
    src_or_site: impl AsRef<Path>,
    max_days: u64,
    today_ymd: &str,
) -> Result<Vec<AuditFinding>> {
    check_freshness_days(
        src_or_site,
        max_days,
        parse_iso_days(today_ymd).unwrap_or(0),
    )
}

fn check_freshness_days(
    src_or_site: impl AsRef<Path>,
    max_days: u64,
    today_days: i64,
) -> Result<Vec<AuditFinding>> {
    let safe = SafeRoot::open(src_or_site)?;
    let mut files = Vec::new();
    collect_docs(safe.path(), "", &mut files)?;
    files.sort();
    let mut findings = Vec::new();
    for rel in files {
        let Ok(text) = safe.read_utf8(&rel, MAX_DOC_BYTES) else {
            continue;
        };
        let Some((date_str, false)) = extract_meta_date(&rel, &text) else {
            continue;
        };
        let Some(doc_days) = parse_iso_days(&date_str) else {
            continue;
        };
        let age = today_days - doc_days;
        if age > max_days as i64 {
            findings.push(AuditFinding {
                severity: "warning".to_owned(),
                rule: "stale_content".to_owned(),
                path: rel,
                message: format!("stale last_modified_at ({date_str}, {age}d > {max_days}d)"),
            });
        }
    }
    Ok(findings)
}

fn collect_docs(dir: &Path, prefix: &str, out: &mut Vec<String>) -> Result<()> {
    for entry in fs::read_dir(dir)? {
        let entry = entry?;
        let meta = fs::symlink_metadata(entry.path())?;
        if meta.file_type().is_symlink() {
            continue;
        }
        let name = entry.file_name().to_string_lossy().into_owned();
        let rel = if prefix.is_empty() {
            name.clone()
        } else {
            format!("{prefix}/{name}")
        };
        if meta.is_dir() && !SKIP_DIRS.contains(&name.as_str()) {
            collect_docs(&entry.path(), &rel, out)?;
        } else if meta.is_file() && (name.ends_with(".md") || name.ends_with(".html")) {
            out.push(rel);
        }
    }
    Ok(())
}

fn extract_meta_date(rel: &str, text: &str) -> Option<(String, bool)> {
    if rel.ends_with(".md") {
        let fm = text
            .strip_prefix("---\n")
            .or_else(|| text.strip_prefix("---\r\n"))?;
        let end = fm.find("\n---")?;
        let (mut date, mut skip) = (None, false);
        for line in fm[..end].lines() {
            let Some((k, v)) = line.split_once(':') else {
                continue;
            };
            let val = v.trim().trim_matches(|c| c == '"' || c == '\'');
            match k.trim() {
                "last_modified_at" => date = val.get(..10).map(str::to_owned),
                "status" if val == "archived" => skip = true,
                "mt_status_page" if val == "true" => skip = true,
                "version" if !val.is_empty() => skip = true,
                "layout" if SKIP_LAYOUTS.contains(&val) => skip = true,
                _ => {}
            }
        }
        date.map(|d| (d, skip))
    } else if let Some(pos) = text.find("\"dateModified\"") {
        let val = text[pos + 14..]
            .trim_start()
            .strip_prefix(':')?
            .trim_start();
        Some((val.strip_prefix('"')?.get(..10)?.to_owned(), false))
    } else {
        None
    }
}

/// Parses `YYYY-MM-DD` strictly and converts it to days since 1970-01-01 (Howard Hinnant).
fn parse_iso_days(raw: &str) -> Option<i64> {
    let s = raw.trim().get(..10)?;
    if s.as_bytes()[4] != b'-' || s.as_bytes()[7] != b'-' {
        return None;
    }
    let (y, m, d): (i64, u32, u32) = (
        s[..4].parse().ok()?,
        s[5..7].parse().ok()?,
        s[8..10].parse().ok()?,
    );
    let leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
    let max_d = match m {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31,
        4 | 6 | 9 | 11 => 30,
        2 if leap => 29,
        2 => 28,
        _ => return None,
    };
    if d == 0 || d > max_d {
        return None;
    }
    let y = y - i64::from(m <= 2);
    let era = y.div_euclid(400);
    let yoe = (y - era * 400) as u64;
    let mp = u64::from(if m > 2 { m - 3 } else { m + 9 });
    let doy = (153 * mp + 2) / 5 + u64::from(d) - 1;
    Some(era * 146_097 + (yoe * 365 + yoe / 4 - yoe / 100 + doy) as i64 - 719_468)
}
