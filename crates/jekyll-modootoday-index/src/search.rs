use std::collections::BTreeMap;

use serde::Serialize;

/// Entry included in generated `search.json` / `search-<lang>.json` Search v2 outputs.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SearchEntry {
    pub title: String,
    pub url: String,
    pub text: String,
    pub headings: Vec<String>,
    pub lang: String,
}

/// Borrowed Search v2 entry avoiding string clones on large sites.
#[derive(Debug, Clone, Copy)]
pub struct SearchEntryRef<'a> {
    pub title: &'a str,
    pub url: &'a str,
    pub text: &'a str,
    pub headings: &'a [String],
    pub lang: &'a str,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SearchOutput {
    pub files: Vec<(String, String)>,
    pub shard_count: usize,
}

#[derive(Serialize)]
struct SearchRecord<'a> {
    title: &'a str,
    url: String,
    text: &'a str,
    headings: &'a [String],
}

/// Emits deterministic Search v2 JSON shards (`search.json` default + `search-<lang>.json`).
pub fn emit_search_shards(
    default_lang: &str,
    baseurl: &str,
    entries: &[SearchEntry],
) -> SearchOutput {
    let refs: Vec<_> = entries
        .iter()
        .map(|e| SearchEntryRef {
            title: &e.title,
            url: &e.url,
            text: &e.text,
            headings: &e.headings,
            lang: &e.lang,
        })
        .collect();
    emit_search_shards_from_refs(default_lang, baseurl, &refs)
}

/// Zero-clone variant of [`emit_search_shards`] accepting borrowed entry slices.
pub fn emit_search_shards_from_refs(
    default_lang: &str,
    baseurl: &str,
    entries: &[SearchEntryRef<'_>],
) -> SearchOutput {
    let def = sanitize_lang(default_lang);
    let trimmed = baseurl.trim().trim_matches('/');
    let base = if trimmed.is_empty() {
        String::new()
    } else {
        format!("/{trimmed}")
    };
    let mut by_lang: BTreeMap<String, Vec<SearchEntryRef<'_>>> = BTreeMap::new();
    for &e in entries {
        let key = if e.lang.trim().is_empty() {
            def.clone()
        } else {
            sanitize_lang(e.lang)
        };
        by_lang.entry(key).or_default().push(e);
    }
    let mut files = Vec::with_capacity(by_lang.len().max(1));
    let def_json = by_lang
        .get(&def)
        .map_or_else(|| "[]".to_owned(), |items| serialize_group(&base, items));
    files.push(("search.json".to_owned(), def_json));
    for (lang, items) in &by_lang {
        if lang != &def {
            files.push((format!("{lang}/search.json"), serialize_group(&base, items)));
        }
    }
    SearchOutput {
        shard_count: by_lang.len(),
        files,
    }
}

fn serialize_group(base: &str, items: &[SearchEntryRef<'_>]) -> String {
    let mut sorted = items.to_vec();
    sorted.sort_by(|a, b| a.url.cmp(b.url));
    let recs: Vec<_> = sorted
        .into_iter()
        .map(|e| SearchRecord {
            title: e.title,
            url: format!("{base}{}", e.url),
            text: e.text,
            headings: e.headings,
        })
        .collect();
    serde_json::to_string(&recs).unwrap_or_else(|_| "[]".to_owned())
}

/// Strips HTML tags, decodes common entities, collapses whitespace, and caps word count.
pub fn html_to_search_text(html: &str, max_words: usize) -> String {
    let (mut plain, mut in_tag) = (String::with_capacity(html.len().min(4096)), false);
    for ch in html.chars() {
        match ch {
            '<' => {
                in_tag = true;
                plain.push(' ');
            }
            '>' => in_tag = false,
            _ if !in_tag => plain.push(ch),
            _ => {}
        }
    }
    let decoded = plain
        .replace("&amp;", "&")
        .replace("&lt;", "<")
        .replace("&gt;", ">")
        .replace("&quot;", "\"")
        .replace("&#39;", "'");
    let mut words = decoded.split_whitespace();
    let iter: Box<dyn Iterator<Item = &str>> = if max_words > 0 {
        Box::new(words.by_ref().take(max_words))
    } else {
        Box::new(words)
    };
    iter.collect::<Vec<_>>().join(" ")
}

pub(crate) fn sanitize_lang(raw: &str) -> String {
    let out: String = raw
        .trim()
        .chars()
        .flat_map(char::to_lowercase)
        .filter(|c| c.is_ascii_alphanumeric() || *c == '-')
        .collect();
    if out.is_empty() {
        "en".to_owned()
    } else {
        out
    }
}

pub(crate) fn norm_base(baseurl: &str) -> String {
    let t = baseurl.trim().trim_matches('/');
    if t.is_empty() {
        String::new()
    } else {
        format!("/{t}")
    }
}
