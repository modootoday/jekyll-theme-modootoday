use jekyll_modootoday_core::escape_html;

use super::showcase::slugify;
use super::{is_supported_component, SectionSpec};

pub(crate) fn exclusive_attr(spec: &SectionSpec, idx1: usize) -> String {
    match spec.exclusive.as_deref() {
        Some("true") => {
            let fb = idx1.to_string();
            let base = spec
                .name
                .as_deref()
                .filter(|n| !n.is_empty())
                .unwrap_or(&fb);
            format!(" name=\"mt-x-{}\"", slugify(base))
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
        specs.iter().all(|s| {
            s.component.as_deref().is_none_or(is_supported_component)
                && (s.visual.as_deref() != Some("code") || s.component.as_deref() == Some("split"))
        })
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
            if out.last_mut().is_none_or(|l| !apply_kv(l, t, strict)) && strict {
                return None;
            }
        } else {
            break;
        }
    }
    Some(out)
}

fn parse_item(raw: &str, strict: bool) -> Option<SectionSpec> {
    let mut spec = SectionSpec::default();
    if let Some(inner) = raw.strip_prefix('{').and_then(|r| r.strip_suffix('}')) {
        return split_top_level(inner)
            .into_iter()
            .all(|p| apply_kv(&mut spec, p, strict) || !strict)
            .then_some(spec);
    }
    if raw.contains(':') {
        return (apply_kv(&mut spec, raw, strict) || !strict).then_some(spec);
    }
    if strict && raw.contains(['{', '}']) {
        return None;
    }
    let n = raw.trim().trim_matches(['"', '\'']);
    spec.name = (!n.is_empty()).then(|| n.to_owned());
    Some(spec)
}

fn apply_kv(spec: &mut SectionSpec, pair: &str, strict: bool) -> bool {
    let Some((k, v)) = pair.split_once(':') else {
        return false;
    };
    let val = v.trim().trim_matches(['"', '\'']);
    let opt = (!val.is_empty()).then(|| val.to_owned());
    match k.trim() {
        "c" => spec.component = opt,
        "name" => spec.name = opt,
        "exclusive" => spec.exclusive = opt,
        "badge" => spec.badge = opt,
        "group" => spec.group = opt,
        "side" if !strict || matches!(val, "start" | "end") => spec.side = opt,
        "ratio" if !strict || matches!(val, "1:1" | "5:7") => spec.ratio = opt,
        "visual" if !strict || val == "code" => spec.visual = opt,
        "chrome" if !strict || val == "terminal" => spec.chrome = opt,
        "cols" => return val.parse().map(|n| spec.cols = Some(n)).is_ok(),
        "collapse" => return val.parse().map(|b| spec.collapse = b).is_ok(),
        "open" => return val.parse().map(|b| spec.open = b).is_ok(),
        "recommended" => {
            let n = val.parse().ok().filter(|&x| x > 0);
            spec.recommended = n;
            return n.is_some();
        }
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
