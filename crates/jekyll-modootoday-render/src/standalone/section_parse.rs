use jekyll_modootoday_core::escape_html;

use crate::standalone::sections::SectionSpec;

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
    let mut lines = yaml.lines();
    let val = lines.find_map(|line| {
        if line.starts_with([' ', '\t']) || line.trim_start().starts_with('#') {
            return None;
        }
        let (k, v) = line.split_once(':')?;
        (k.trim() == "sections").then(|| v.trim())
    })?;
    if !val.is_empty() {
        let inner = val.strip_prefix('[')?.strip_suffix(']')?.trim();
        return if inner.is_empty() {
            Some(Vec::new())
        } else {
            Some(split_top_level(inner).into_iter().map(parse_item).collect())
        };
    }
    let mut out: Vec<SectionSpec> = Vec::new();
    for line in lines {
        let t = line.trim();
        if t.is_empty() || t.starts_with('#') {
            continue;
        }
        let indented = line.starts_with([' ', '\t']);
        if let Some(rest) = t
            .strip_prefix('-')
            .filter(|r| r.is_empty() || r.starts_with(' '))
        {
            out.push(parse_item(rest.trim()));
        } else if indented {
            if let Some(last) = out.last_mut() {
                apply_kv(last, t);
            }
        } else {
            break;
        }
    }
    Some(out)
}

pub(crate) fn slugify(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    let mut dash = false;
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

fn parse_item(raw: &str) -> SectionSpec {
    let mut spec = SectionSpec::default();
    if let Some(inner) = raw.strip_prefix('{').and_then(|r| r.strip_suffix('}')) {
        for pair in split_top_level(inner) {
            apply_kv(&mut spec, pair);
        }
    } else if raw.contains(':') {
        apply_kv(&mut spec, raw);
    } else {
        let name = raw.trim().trim_matches(['"', '\'']);
        if !name.is_empty() {
            spec.name = Some(name.to_owned());
        }
    }
    spec
}

fn apply_kv(spec: &mut SectionSpec, pair: &str) {
    let Some((k, v)) = pair.split_once(':') else {
        return;
    };
    let val = v.trim().trim_matches(['"', '\'']);
    match k.trim() {
        "c" => spec.component = (!val.is_empty()).then(|| val.to_owned()),
        "name" => spec.name = (!val.is_empty()).then(|| val.to_owned()),
        "cols" => spec.cols = val.parse().ok(),
        "exclusive" => spec.exclusive = (!val.is_empty()).then(|| val.to_owned()),
        "badge" => spec.badge = (!val.is_empty()).then(|| val.to_owned()),
        _ => {}
    }
}

fn split_top_level(s: &str) -> Vec<&str> {
    let (mut out, mut start, mut depth, mut quote) = (Vec::new(), 0, 0usize, None::<char>);
    for (i, ch) in s.char_indices() {
        if let Some(q) = quote {
            if ch == q {
                quote = None;
            }
            continue;
        }
        match ch {
            '"' | '\'' => quote = Some(ch),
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
    if !tail.is_empty() {
        out.push(tail);
    }
    out
}
