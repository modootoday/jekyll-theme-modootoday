/// Theme layouts natively rendered by the streaming pipeline without Jekyll fallback.
const THEME_LAYOUTS: &[&str] = &[
    "",
    "doc",
    "page",
    "post",
    "wide",
    "minimal",
    "reference",
    "detail",
];

/// Aggregate layouts that depend on cross-page state and always go through fallback/generators.
const AGGREGATE_LAYOUTS: &[&str] = &[
    "llms",
    "llms-full",
    "sitemap",
    "search",
    "search-chunks",
    "feed",
    "podcast-feed",
    "changelog-feed",
    "schemamap",
    "schema-feed",
    "directory",
    "blog",
    "news",
];

/// Front matter keys that trigger layout components requiring full Jekyll rendering.
const DYNAMIC_FM_KEYS: &[&str] = &[
    "hero",
    "sections",
    "diagrams",
    "chart",
    "openapi_try",
    "graphql_try",
    "zoom",
    "print",
];

/// Returns `true` when raw YAML front matter declares keys needing Jekyll fallback rendering.
pub fn has_dynamic_front_matter(yaml_header: &str) -> bool {
    for line in yaml_header.lines() {
        let trimmed = line.trim();
        if trimmed.is_empty() || trimmed.starts_with('#') || line.starts_with([' ', '\t']) {
            continue;
        }
        if let Some((key, val)) = trimmed.split_once(':') {
            let k = key.trim();
            let v = val.trim().trim_matches(['"', '\'']);
            if DYNAMIC_FM_KEYS.contains(&k) && !v.eq_ignore_ascii_case("false") {
                return true;
            }
        }
    }
    false
}

/// Returns `true` when a page uses custom Liquid tags/expressions outside code/`{% raw %}`,
/// an aggregate layout, or a non-theme layout requiring Jekyll fallback rendering.
pub fn needs_jekyll_fallback(layout: &str, body: &str) -> bool {
    let l = layout.trim();
    if AGGREGATE_LAYOUTS.contains(&l) || !THEME_LAYOUTS.contains(&l) {
        return true;
    }
    contains_liquid_outside_code(body)
}

fn contains_liquid_outside_code(body: &str) -> bool {
    let mut fence: Option<(char, usize)> = None;
    let mut in_raw = false;
    for line in body.lines() {
        let trimmed = line.trim_start();
        if let Some((ch, min_len)) = fence {
            let count = trimmed.chars().take_while(|&c| c == ch).count();
            if count >= min_len && trimmed[count..].trim().is_empty() {
                fence = None;
            }
            continue;
        }
        if let Some(open) = parse_fence(trimmed) {
            fence = Some(open);
            continue;
        }
        if scan_line_liquid(line, &mut in_raw) {
            return true;
        }
    }
    false
}

fn scan_line_liquid(line: &str, in_raw: &mut bool) -> bool {
    let bytes = line.as_bytes();
    let mut i = 0;
    let mut inline_ticks: usize = 0;
    while i < bytes.len() {
        if bytes[i] == b'`' {
            let mut n = 0;
            while i + n < bytes.len() && bytes[i + n] == b'`' {
                n += 1;
            }
            if inline_ticks == 0 {
                inline_ticks = n;
            } else if n == inline_ticks {
                inline_ticks = 0;
            }
            i += n;
            continue;
        }
        if inline_ticks == 0 && i + 1 < bytes.len() && bytes[i] == b'{' {
            let rest = &line[i..];
            if *in_raw {
                if let Some(end) = find_raw_tag(rest, "endraw") {
                    *in_raw = false;
                    i += end;
                    continue;
                }
            } else if let Some(end) = find_raw_tag(rest, "raw") {
                *in_raw = true;
                i += end;
                continue;
            } else if bytes[i + 1] == b'%' || bytes[i + 1] == b'{' {
                return true;
            }
        }
        i += 1;
    }
    false
}

fn find_raw_tag(s: &str, name: &str) -> Option<usize> {
    let close = s.strip_prefix("{%")?.find("%}")?;
    let inner = s[2..close + 2].trim().trim_matches('-').trim();
    (inner == name).then_some(close + 4)
}

fn parse_fence(trimmed: &str) -> Option<(char, usize)> {
    let first = trimmed.chars().next()?;
    if first != '`' && first != '~' {
        return None;
    }
    let count = trimmed.chars().take_while(|&c| c == first).count();
    (count >= 3).then_some((first, count))
}
