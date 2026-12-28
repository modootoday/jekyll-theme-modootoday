use std::{collections::BTreeMap, fs, io::ErrorKind};

use jekyll_modootoday_core::{sha256_hex, EngineError, Result, SafeRoot};

pub(crate) const IMAGE_DIMS_REL: &str = "_data/image_dims.yml";
const MAX_IMAGE_DIMS_BYTES: u64 = 8 * 1024 * 1024;

/// Parsed `_data/image_dims.yml` lookup map and deterministic cache digest.
#[derive(Debug, Clone, Default)]
pub(crate) struct ImageDims {
    pub map: BTreeMap<String, [u32; 2]>,
    pub digest: String,
}

/// Loads optional `_data/image_dims.yml` from `src`, rejecting symlinks.
pub(crate) fn load_image_dims(src: &SafeRoot) -> Result<ImageDims> {
    let data = src.path().join("_data");
    let meta = match fs::symlink_metadata(&data) {
        Ok(m) => m,
        Err(e) if e.kind() == ErrorKind::NotFound => return Ok(ImageDims::default()),
        Err(e) => return Err(e.into()),
    };
    if meta.file_type().is_symlink() {
        return Err(EngineError::SymlinkRejected(IMAGE_DIMS_REL.into()));
    }
    let dims = fs::symlink_metadata(data.join("image_dims.yml"));
    if !meta.is_dir() || matches!(dims, Err(e) if e.kind() == ErrorKind::NotFound) {
        return Ok(ImageDims::default());
    }
    let map = parse_image_dims_yaml(&src.read_utf8(IMAGE_DIMS_REL, MAX_IMAGE_DIMS_BYTES)?);
    Ok(ImageDims {
        digest: digest_image_dims(&map),
        map,
    })
}

/// Linearly parses `"/path": {w: W, h: H}` entries matching `ImageDims.format_yaml`.
pub(crate) fn parse_image_dims_yaml(yaml: &str) -> BTreeMap<String, [u32; 2]> {
    yaml.lines()
        .map(str::trim)
        .filter(|l| !l.is_empty() && !l.starts_with('#') && *l != "{}")
        .filter_map(|l| {
            let (k, r) = parse_yaml_scalar(l, true)?;
            Some((k, parse_wh(r.trim()).filter(|[w, h]| *w > 0 && *h > 0)?))
        })
        .collect()
}

/// Stable SHA-256 hex digest over sorted `(path, w, h)` entries (`""` when empty).
pub(crate) fn digest_image_dims(map: &BTreeMap<String, [u32; 2]>) -> String {
    if map.is_empty() {
        return String::new();
    }
    let mut buf = Vec::with_capacity(map.len().saturating_mul(32));
    map.iter().for_each(|(k, [w, h])| {
        buf.extend_from_slice(&(k.len() as u32).to_le_bytes());
        buf.extend(k.bytes());
        buf.extend_from_slice(&w.to_le_bytes());
        buf.extend_from_slice(&h.to_le_bytes());
    });
    sha256_hex(&buf)
}

pub(crate) fn parse_yaml_scalar(s: &str, expect_colon: bool) -> Option<(String, &str)> {
    let (bytes, q) = (s.as_bytes(), *s.as_bytes().first()?);
    if q != b'"' && q != b'\'' {
        return if expect_colon {
            let (k, r) = s.split_once(':')?;
            (!k.trim().is_empty()).then(|| (k.trim().to_owned(), r))
        } else {
            Some((s.trim().to_owned(), ""))
        };
    }
    let (mut out, mut i) = (String::new(), 1);
    while i < bytes.len() {
        let b = bytes[i];
        if q == b'"' && b == b'\\' {
            let ch = match *bytes.get(i + 1)? {
                b'"' => '"',
                b'\\' => '\\',
                b'/' => '/',
                b'n' => '\n',
                b'r' => '\r',
                b't' => '\t',
                _ => return None,
            };
            out.push(ch);
            i += 2;
        } else if b == q {
            let tail = &s[i + 1..];
            let r = if expect_colon {
                tail.trim_start().strip_prefix(':')?
            } else {
                tail
            };
            return (!out.is_empty()).then_some((out, r));
        } else {
            let c = s[i..].chars().next()?;
            out.push(c);
            i += c.len_utf8();
        }
    }
    None
}

fn parse_wh(s: &str) -> Option<[u32; 2]> {
    let (mut w, mut h) = (None, None);
    for pair in s.strip_prefix('{')?.strip_suffix('}')?.split(',') {
        let (k, v) = pair.split_once(':')?;
        match k.trim() {
            "w" => w = Some(v.trim().parse().ok()?),
            "h" => h = Some(v.trim().parse().ok()?),
            _ => return None,
        }
    }
    Some([w?, h?])
}
