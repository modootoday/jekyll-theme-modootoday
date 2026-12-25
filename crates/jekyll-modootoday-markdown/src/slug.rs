use std::collections::HashMap;

/// Kramdown-compatible ASCII + CJK heading slugifier.
/// Lowercases, turns runs of whitespace/punctuation into `-`, keeps ASCII alnum
/// and Unicode letters/digits, and strips leading/trailing dashes.
pub fn slugify(raw: &str) -> String {
    let mut out = String::with_capacity(raw.len());
    let mut prev_dash = false;
    for ch in raw.chars().flat_map(char::to_lowercase) {
        if ch.is_ascii_alphanumeric() || ch.is_alphanumeric() {
            out.push(ch);
            prev_dash = false;
        } else if (ch == '-' || ch == '_' || ch.is_whitespace()) && !prev_dash && !out.is_empty() {
            out.push('-');
            prev_dash = true;
        }
    }
    while out.ends_with('-') {
        out.pop();
    }
    if out.is_empty() {
        "section".to_owned()
    } else {
        out
    }
}

/// Tracks heading IDs within a single document and appends `-1`, `-2`, ... on collisions.
#[derive(Debug, Default)]
pub struct SlugRegistry {
    counts: HashMap<String, usize>,
}

impl SlugRegistry {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn unique(&mut self, text: &str, explicit_id: Option<&str>) -> String {
        let base = explicit_id
            .filter(|s| !s.trim().is_empty())
            .map(|s| s.trim().to_owned())
            .unwrap_or_else(|| slugify(text));
        let entry = self.counts.entry(base.clone()).or_insert(0);
        let idx = *entry;
        *entry += 1;
        if idx == 0 {
            base
        } else {
            format!("{base}-{idx}")
        }
    }
}
