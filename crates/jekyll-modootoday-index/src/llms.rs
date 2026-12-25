use std::collections::BTreeMap;

/// Entry included in generated `llms.txt` / `llms-<section>.txt` outputs.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LlmsEntry {
    pub title: String,
    pub url: String,
    pub description: String,
    pub section: String,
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
    let mut by_section: BTreeMap<String, Vec<&LlmsEntry>> = BTreeMap::new();
    for e in entries {
        let key = sanitize_section(&e.section);
        by_section.entry(key).or_default().push(e);
    }
    let mut files = Vec::new();
    let mut root = format!("# {site_title}\n\n");
    let shard_mode = entries.len() > full_max_pages && !by_section.is_empty();
    if shard_mode {
        root.push_str("## Sections\n\n");
        for (sec, items) in &by_section {
            let fname = format!("llms-{sec}.txt");
            root.push_str(&format!("- [{sec}](/{fname}): {} pages\n", items.len()));
            let mut body = format!("# {site_title} - {sec}\n\n");
            let mut sorted: Vec<&&LlmsEntry> = items.iter().collect();
            sorted.sort_by(|a, b| a.url.cmp(&b.url));
            for it in sorted {
                if it.description.is_empty() {
                    body.push_str(&format!("- [{}]({})\n", it.title, it.url));
                } else {
                    body.push_str(&format!(
                        "- [{}]({}): {}\n",
                        it.title, it.url, it.description
                    ));
                }
            }
            files.push((fname, body));
        }
        let shard_count = files.len();
        files.insert(0, ("llms.txt".to_owned(), root));
        LlmsOutput {
            files,
            shard_count,
            included_full: false,
        }
    } else {
        let mut sorted: Vec<&LlmsEntry> = entries.iter().collect();
        sorted.sort_by(|a, b| a.url.cmp(&b.url));
        for it in sorted {
            if it.description.is_empty() {
                root.push_str(&format!("- [{}]({})\n", it.title, it.url));
            } else {
                root.push_str(&format!(
                    "- [{}]({}): {}\n",
                    it.title, it.url, it.description
                ));
            }
        }
        files.push(("llms.txt".to_owned(), root));
        LlmsOutput {
            files,
            shard_count: 0,
            included_full: entries.len() <= full_max_pages,
        }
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
