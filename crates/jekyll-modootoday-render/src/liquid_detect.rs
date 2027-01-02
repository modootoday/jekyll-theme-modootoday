use crate::standalone::sections::sections_are_native;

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
    has_dynamic_front_matter_for(yaml_header, "", false)
}

pub use crate::theme::layouts::home::hero_is_native;

/// Variant of `has_dynamic_front_matter` allowing native `hero:` on all layouts when `theme_shell` is active.
pub fn has_dynamic_front_matter_for(yaml_header: &str, _layout: &str, theme_shell: bool) -> bool {
    let allow_hero = theme_shell && hero_is_native(yaml_header);
    let mut has_sections = false;
    for line in yaml_header.lines() {
        let t = line.trim();
        if t.is_empty() || t.starts_with('#') || line.starts_with([' ', '\t']) {
            continue;
        }
        let Some((key, val)) = t.split_once(':') else {
            continue;
        };
        let (k, v) = (key.trim(), val.trim().trim_matches(['"', '\'']));
        if allow_hero && k == "hero" {
            continue;
        }
        if DYNAMIC_FM_KEYS.contains(&k) && !v.eq_ignore_ascii_case("false") {
            if k == "sections" && !has_sections {
                has_sections = true;
            } else {
                return true;
            }
        }
    }
    has_sections && !sections_are_native(yaml_header)
}

pub fn needs_jekyll_fallback(layout: &str, body: &str) -> bool {
    needs_jekyll_fallback_for(layout, body, false)
}

pub fn needs_jekyll_fallback_for(layout: &str, body: &str, theme_shell: bool) -> bool {
    let l = layout.trim();
    if !(theme_shell && crate::theme::layouts::parse::is_parity_layout(l))
        && (AGGREGATE_LAYOUTS.contains(&l) || !THEME_LAYOUTS.contains(&l))
    {
        return true;
    }
    contains_liquid_outside_code(body)
}

fn contains_liquid_outside_code(body: &str) -> bool {
    let (mut fence, mut in_raw) = (None::<(char, usize)>, false);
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
    let (bytes, mut i, mut inline_ticks) = (line.as_bytes(), 0, 0usize);
    while i < bytes.len() {
        if bytes[i] == b'`' {
            let n = bytes[i..].iter().take_while(|&&b| b == b'`').count();
            inline_ticks = match inline_ticks {
                0 => n,
                k if k == n => 0,
                k => k,
            };
            i += n;
            continue;
        }
        if inline_ticks == 0 && i + 1 < bytes.len() && bytes[i] == b'{' {
            let rest = &line[i..];
            if let Some(end) = find_raw_tag(rest, if *in_raw { "endraw" } else { "raw" }) {
                *in_raw = !*in_raw;
                i += end;
                continue;
            }
            if !*in_raw && matches!(bytes[i + 1], b'%' | b'{') {
                return true;
            }
        }
        i += 1;
    }
    false
}

fn find_raw_tag(s: &str, name: &str) -> Option<usize> {
    let close = s.strip_prefix("{%")?.find("%}")?;
    (s[2..close + 2].trim().trim_matches('-').trim() == name).then_some(close + 4)
}

fn parse_fence(trimmed: &str) -> Option<(char, usize)> {
    let first = trimmed.chars().next()?;
    let count = trimmed.chars().take_while(|&c| c == first).count();
    (matches!(first, '`' | '~') && count >= 3).then_some((first, count))
}
