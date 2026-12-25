use std::collections::{BTreeMap, HashMap, HashSet};

use jekyll_modootoday_core::{BacklinkEntry, BuildIndex, StringInterner};

use crate::crumbs::compute_crumbs;

/// Minimal page input for building `_data/build_index.json` schema v1.
#[derive(Debug, Clone)]
pub struct GraphPage {
    pub url: String,
    pub title: String,
    pub has_twin: bool,
    pub links: Vec<String>,
}

/// Borrowed page input avoiding string and link-vector clones on large graphs.
#[derive(Debug, Clone, Copy)]
pub struct GraphPageRef<'a> {
    pub url: &'a str,
    pub title: &'a str,
    pub has_twin: bool,
    pub links: &'a [String],
}

/// Builds a deterministic `_data/build_index.json` schema v1 using a `u32` string arena
/// to keep memory bounded on 100,000+ page graphs.
pub fn build_index(pages: &[GraphPage]) -> BuildIndex {
    let refs: Vec<GraphPageRef<'_>> = pages
        .iter()
        .map(|p| GraphPageRef {
            url: &p.url,
            title: &p.title,
            has_twin: p.has_twin,
            links: &p.links,
        })
        .collect();
    build_index_from_refs(&refs)
}

/// Zero-clone variant of [`build_index`] accepting borrowed page metadata slices.
pub fn build_index_from_refs(pages: &[GraphPageRef<'_>]) -> BuildIndex {
    let mut arena = StringInterner::with_capacity(pages.len().saturating_mul(2));
    let mut sorted_urls: Vec<u32> = Vec::with_capacity(pages.len());
    let mut titles: HashMap<u32, String> = HashMap::with_capacity(pages.len());
    let mut twin_ids: Vec<(u32, String)> = Vec::new();
    let mut edges: HashMap<u32, HashSet<u32>> = HashMap::new();

    for p in pages {
        if p.url.is_empty() {
            continue;
        }
        let id = arena.intern(p.url);
        if titles.insert(id, p.title.to_owned()).is_none() {
            sorted_urls.push(id);
        }
        if p.has_twin {
            twin_ids.push((id, twin_url_for(p.url)));
        }
    }
    for p in pages {
        let Some(src_id) = arena.lookup(p.url) else {
            continue;
        };
        for raw_link in p.links {
            if let Some(dst_id) = arena.lookup(normalize_target(raw_link).as_ref()) {
                if dst_id != src_id {
                    edges.entry(dst_id).or_default().insert(src_id);
                }
            }
        }
    }

    sorted_urls.sort_by(|&a, &b| arena.get(a).cmp(&arena.get(b)));
    let url_strings: Vec<&str> = sorted_urls.iter().filter_map(|&id| arena.get(id)).collect();
    let page_urls_bar = if url_strings.is_empty() {
        "||".to_owned()
    } else {
        format!("|{}|", url_strings.join("|"))
    };

    let mut twins = BTreeMap::new();
    for (id, twin) in twin_ids {
        if let Some(u) = arena.get(id) {
            twins.insert(u.to_owned(), twin);
        }
    }

    let mut backlinks = BTreeMap::new();
    for (dst_id, srcs) in edges {
        let Some(dst) = arena.get(dst_id) else {
            continue;
        };
        let mut entries: Vec<BacklinkEntry> = srcs
            .into_iter()
            .filter_map(|sid| {
                let u = arena.get(sid)?;
                let t = titles.get(&sid).map(String::as_str).unwrap_or("");
                Some(BacklinkEntry {
                    url: u.to_owned(),
                    title: if t.is_empty() { u } else { t }.to_owned(),
                })
            })
            .collect();
        entries.sort_by(|a, b| a.url.cmp(&b.url));
        backlinks.insert(dst.to_owned(), entries);
    }

    let mut crumbs = BTreeMap::new();
    for &id in &sorted_urls {
        let Some(url) = arena.get(id) else {
            continue;
        };
        let trail = compute_crumbs(url, &arena, &titles);
        if !trail.is_empty() {
            crumbs.insert(url.to_owned(), trail);
        }
    }

    BuildIndex {
        version: 1,
        page_urls_bar,
        twins,
        backlinks,
        crumbs,
    }
}

pub fn twin_url_for(url: &str) -> String {
    if url == "/" {
        "/index.md".to_owned()
    } else if url.ends_with(".html") {
        format!("{}.md", url.trim_end_matches(".html"))
    } else if url.ends_with('/') {
        format!("{url}index.md")
    } else {
        format!("{url}.md")
    }
}

fn normalize_target(raw: &str) -> std::borrow::Cow<'_, str> {
    let base = raw.split('#').next().unwrap_or(raw);
    let no_q = base.split('?').next().unwrap_or(base);
    if no_q.starts_with('/') {
        std::borrow::Cow::Borrowed(no_q)
    } else {
        std::borrow::Cow::Owned(format!("/{no_q}"))
    }
}
