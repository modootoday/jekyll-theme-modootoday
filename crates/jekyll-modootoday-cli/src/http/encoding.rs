//! Precompressed `.br` / `.gz` sidecar negotiation for `jekyll-modootoday serve`.

use std::fs;
use std::path::{Path, PathBuf};

/// Parses an HTTP `Accept-Encoding` header (RFC 9110 §12.5.3) into q-values `(br_q, gzip_q)`.
pub(crate) fn parse_accept_encoding_q(hdr: &str) -> (f32, f32) {
    let mut br_q = 0.0f32;
    let mut gz_q = 0.0f32;
    let mut br_blocked = false;
    let mut gz_blocked = false;
    for part in hdr.split(',') {
        let mut segs = part.split(';');
        let name = segs.next().unwrap_or("").trim().to_ascii_lowercase();
        let mut q = 1.0f32;
        for p in segs {
            if let Some((k, v)) = p.split_once('=') {
                if k.trim().eq_ignore_ascii_case("q") {
                    q = match v.trim().parse::<f32>() {
                        Ok(val) if val.is_finite() && (0.0..=1.0).contains(&val) => val,
                        _ => 0.0,
                    };
                }
            }
        }
        match name.as_str() {
            "br" if q == 0.0 => br_blocked = true,
            "br" => br_q = br_q.max(q),
            "gzip" if q == 0.0 => gz_blocked = true,
            "gzip" => gz_q = gz_q.max(q),
            _ => {}
        }
    }
    (
        if br_blocked { 0.0 } else { br_q },
        if gz_blocked { 0.0 } else { gz_q },
    )
}

/// Returns `(sidecar_path, encoding_token, sidecar_exists)` for safe non-symlink `.br`/`.gz` sidecars.
pub(crate) fn pick_sidecar(
    path: &Path,
    accept_encoding: &str,
    max_bytes: u64,
) -> (Option<(PathBuf, &'static str)>, bool) {
    let br = check_sidecar(path, "br", max_bytes);
    let gz = check_sidecar(path, "gz", max_bytes);
    let any_exists = br.is_some() || gz.is_some();
    if !any_exists {
        return (None, false);
    }
    let (br_q, gz_q) = parse_accept_encoding_q(accept_encoding);
    let chosen = match (br.filter(|_| br_q > 0.0), gz.filter(|_| gz_q > 0.0)) {
        (Some(_b), Some(g)) if gz_q > br_q => Some((g, "gzip")),
        (Some(b), Some(_)) => Some((b, "br")),
        (Some(b), None) => Some((b, "br")),
        (None, Some(g)) => Some((g, "gzip")),
        (None, None) => None,
    };
    (chosen, true)
}

fn check_sidecar(path: &Path, ext: &str, max_bytes: u64) -> Option<PathBuf> {
    let mut os = path.as_os_str().to_os_string();
    os.push(".");
    os.push(ext);
    let sidecar = PathBuf::from(os);
    let meta = fs::symlink_metadata(&sidecar).ok()?;
    if meta.file_type().is_symlink() || !meta.is_file() || meta.len() > max_bytes {
        return None;
    }
    Some(sidecar)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_accept_encoding_q_values_case_insensitively() {
        assert_eq!(parse_accept_encoding_q("gzip, deflate, br"), (1.0, 1.0));
        assert_eq!(parse_accept_encoding_q("br;Q=0, gzip;q=0.8"), (0.0, 0.8));
        assert_eq!(parse_accept_encoding_q("br;q=0.5, gzip;q=0.9"), (0.5, 0.9));
        assert_eq!(parse_accept_encoding_q("br;q=0, br"), (0.0, 0.0));
        assert_eq!(parse_accept_encoding_q("br;q=NaN, gzip"), (0.0, 1.0));
        assert_eq!(parse_accept_encoding_q("identity"), (0.0, 0.0));
    }
}
