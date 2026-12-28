use jekyll_modootoday_core::escape_html;

use crate::standalone::sections::{is_supported_component, SectionSpec};

pub(crate) fn exclusive_attr(spec: &SectionSpec, idx1: usize) -> String {
    match spec.exclusive.as_deref() {
        Some("true") => {
            let fb = idx1.to_string();
            let base = spec.name.as_deref().filter(|n| !n.is_empty());
            format!(" name=\"mt-x-{}\"", slugify(base.unwrap_or(&fb)))
        }
        Some(g) if !g.is_empty() && !g.eq_ignore_ascii_case("false") => {
            format!(" name=\"mt-x-{}\"", escape_html(g))
        }
        _ => String::new(),
    }
}

/// Parses a front matter `sections:` list (inline flow or block YAML subset).
pub fn parse_sections_yaml(yaml: &str) -> Option<Vec<SectionSpec>> {
    parse_sections_impl(yaml, false)
}

/// Returns `true` when `sections:` parses cleanly with only natively supported components/keys.
pub(crate) fn sections_are_native(yaml: &str) -> bool {
    parse_sections_impl(yaml, true).is_some_and(|specs| {
        specs
            .iter()
            .all(|s| s.component.as_deref().is_none_or(is_supported_component))
    })
}

fn parse_sections_impl(yaml: &str, strict: bool) -> Option<Vec<SectionSpec>> {
    let mut lines = yaml.lines();
    let val = lines.find_map(|l| {
        if l.starts_with([' ', '\t']) || l.trim_start().starts_with('#') {
            return None;
        }
        let (k, v) = l.split_once(':')?;
        (k.trim() == "sections").then(|| v.trim())
    })?;
    if !val.is_empty() {
        let inner = val.strip_prefix('[')?.strip_suffix(']')?.trim();
        if inner.is_empty() {
            return Some(Vec::new());
        }
        let f = |r| parse_item(r, strict);
        return split_top_level(inner).into_iter().map(f).collect();
    }
    let mut out = Vec::new();
    for line in lines {
        let t = line.trim();
        if t.is_empty() || t.starts_with('#') {
            continue;
        }
        if let Some(r) = t
            .strip_prefix('-')
            .filter(|x| x.is_empty() || x.starts_with(' '))
        {
            out.push(parse_item(r.trim(), strict)?);
        } else if line.starts_with([' ', '\t']) {
            if out.last_mut().is_none_or(|l| !apply_kv(l, t)) && strict {
                return None;
            }
        } else {
            break;
        }
    }
    Some(out)
}

pub(crate) fn slugify(s: &str) -> String {
    let (mut out, mut dash) = (String::with_capacity(s.len()), false);
    for ch in s.chars().flat_map(|c| c.to_lowercase()) {
        if ch.is_ascii_alphanumeric() {
            out.push(ch);
            dash = false;
        } else if !out.is_empty() && !dash {
            out.push('-');
            dash = true;
        }
    }
    out.trim_end_matches('-').to_owned()
}

fn parse_item(raw: &str, strict: bool) -> Option<SectionSpec> {
    let mut spec = SectionSpec::default();
    if let Some(inner) = raw.strip_prefix('{').and_then(|r| r.strip_suffix('}')) {
        for p in split_top_level(inner) {
            if !apply_kv(&mut spec, p) && strict {
                return None;
            }
        }
    } else if raw.contains(':') {
        if !apply_kv(&mut spec, raw) && strict {
            return None;
        }
    } else if strict && raw.contains(['{', '}']) {
        return None;
    } else {
        let n = raw.trim().trim_matches(['"', '\'']);
        spec.name = (!n.is_empty()).then(|| n.to_owned());
    }
    Some(spec)
}

fn apply_kv(spec: &mut SectionSpec, pair: &str) -> bool {
    let Some((k, v)) = pair.split_once(':') else {
        return false;
    };
    let val = v.trim().trim_matches(['"', '\'']);
    let opt = (!val.is_empty()).then(|| val.to_owned());
    match k.trim() {
        "c" => spec.component = opt,
        "name" => spec.name = opt,
        "cols" => return val.parse().map(|n| spec.cols = Some(n)).is_ok(),
        "exclusive" => spec.exclusive = opt,
        "badge" => spec.badge = opt,
        "collapse" => return val.parse().map(|b| spec.collapse = b).is_ok(),
        "open" => return val.parse().map(|b| spec.open = b).is_ok(),
        _ => return false,
    }
    true
}

fn split_top_level(s: &str) -> Vec<&str> {
    let (mut out, mut start, mut depth, mut q) = (Vec::new(), 0, 0usize, None::<char>);
    for (i, ch) in s.char_indices() {
        if q.is_some() {
            q = q.filter(|&c| c != ch);
            continue;
        }
        match ch {
            '"' | '\'' => q = Some(ch),
            '{' => depth += 1,
            '}' => depth = depth.saturating_sub(1),
            ',' if depth == 0 => {
                out.push(s[start..i].trim());
                start = i + 1;
            }
            _ => {}
        }
    }
    let tail = s[start..].trim();
    out.extend((!tail.is_empty()).then_some(tail));
    out
}
