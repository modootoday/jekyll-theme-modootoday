use std::collections::BTreeMap;

/// Entry included in generated `llms.txt` / `llms-<section>.txt` outputs.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LlmsEntry {
    pub title: String,
    pub url: String,
    pub description: String,
    pub section: String,
}

/// Borrowed `llms.txt` entry avoiding string clones on large sites.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct LlmsEntryRef<'a> {
    pub title: &'a str,
    pub url: &'a str,
    pub description: &'a str,
    pub section: &'a str,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LlmsOutput {
    pub files: Vec<(String, String)>,
    pub shard_count: usize,
    pub included_full: bool,
}

/// Emits section-sharded `llms-<section>.txt` plus root `llms.txt` index.
/// Skips monolithic `llms-full.txt` whenever `entries.len() > full_max_pages`.
pub fn emit_llms_shards(
    site_title: &str,
    entries: &[LlmsEntry],
    full_max_pages: usize,
) -> LlmsOutput {
    let refs: Vec<_> = entries
        .iter()
        .map(|e| LlmsEntryRef { title: &e.title, url: &e.url, description: &e.description, section: &e.section })
        .collect();
    emit_llms_shards_from_refs(site_title, &refs, full_max_pages)
}

/// Zero-clone variant of [`emit_llms_shards`] accepting borrowed entry slices.
pub fn emit_llms_shards_from_refs(
    site_title: &str,
    entries: &[LlmsEntryRef<'_>],
    full_max_pages: usize,
) -> LlmsOutput {
    emit_llms_shards_with_baseurl(site_title, "", entries, full_max_pages)
}

/// Zero-clone variant prefixing generated `llms-*.txt` and entry URLs with normalized `baseurl`.
pub fn emit_llms_shards_with_baseurl(
    site_title: &str,
    baseurl: &str,
    entries: &[LlmsEntryRef<'_>],
    full_max_pages: usize,
) -> LlmsOutput {
    let base = crate::search::norm_base(baseurl);
    let mut by_section: BTreeMap<String, Vec<LlmsEntryRef<'_>>> = BTreeMap::new();
    for &e in entries {
        by_section
            .entry(sanitize_section(e.section))
            .or_default()
            .push(e);
    }
    let (mut files, mut root) = (Vec::new(), format!("# {site_title}\n\n"));
    if entries.len() > full_max_pages && !by_section.is_empty() {
        root.push_str("## Sections\n\n");
        for (sec, mut items) in by_section {
            let fname = format!("llms-{sec}.txt");
            let n = items.len();
            root.push_str(&format!("- [{sec}]({base}/{fname}): {n} pages\n"));
            let mut body = format!("# {site_title} - {sec}\n\n");
            items.sort_by(|a, b| a.url.cmp(b.url));
            write_entries(&mut body, &base, &items);
            files.push((fname, body));
        }
        let shard_count = files.len();
        files.insert(0, ("llms.txt".into(), root));
        return LlmsOutput {
            files,
            shard_count,
            included_full: false,
        };
    }
    let mut sorted = entries.to_vec();
    sorted.sort_by(|a, b| a.url.cmp(b.url));
    write_entries(&mut root, &base, &sorted);
    files.push(("llms.txt".into(), root));
    let included_full = entries.len() <= full_max_pages;
    if included_full {
        let mut full = format!("# {site_title}\n\n");
        for it in &sorted {
            let (t, d) = (it.title, it.description);
            full.push_str(&format!(
                "## {t}\nURL: {}\n\n{d}\n\n",
                resolve_url(&base, it.url)
            ));
        }
        files.push(("llms-full.txt".into(), full));
    }
    LlmsOutput {
        files,
        shard_count: 0,
        included_full,
    }
}

fn resolve_url(base: &str, url: &str) -> String {
    if url.starts_with('/') {
        format!("{base}{url}")
    } else {
        url.into()
    }
}

fn write_entries(out: &mut String, base: &str, items: &[LlmsEntryRef<'_>]) {
    for it in items {
        let u = resolve_url(base, it.url);
        let suffix = if it.description.is_empty() {
            String::new()
        } else {
            format!(": {}", it.description)
        };
        out.push_str(&format!("- [{}]({u}){suffix}\n", it.title));
    }
}

fn sanitize_section(raw: &str) -> String {
    let mut out = String::new();
    for ch in raw.chars().flat_map(char::to_lowercase) {
        if ch.is_ascii_alphanumeric() || ch == '-' {
            out.push(ch);
        } else if (ch == '_' || ch == '/' || ch == ' ') && !out.ends_with('-') && !out.is_empty() {
            out.push('-');
        }
    }
    while out.ends_with('-') {
        out.pop();
    }
    if out.is_empty() {
        "docs".to_owned()
    } else {
        out
    }
}
