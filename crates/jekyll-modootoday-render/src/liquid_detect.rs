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

/// Returns `true` when a page uses custom Liquid tags/expressions outside fenced code blocks,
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
        let mut in_inline = false;
        let bytes = line.as_bytes();
        let mut i = 0;
        while i < bytes.len() {
            if bytes[i] == b'`' {
                in_inline = !in_inline;
                i += 1;
                continue;
            }
            if !in_inline
                && i + 1 < bytes.len()
                && bytes[i] == b'{'
                && (bytes[i + 1] == b'%' || bytes[i + 1] == b'{')
            {
                return true;
            }
            i += 1;
        }
    }
    false
}

fn parse_fence(trimmed: &str) -> Option<(char, usize)> {
    let first = trimmed.chars().next()?;
    if first != '`' && first != '~' {
        return None;
    }
    let count = trimmed.chars().take_while(|&c| c == first).count();
    (count >= 3).then_some((first, count))
}
