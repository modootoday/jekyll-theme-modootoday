use std::collections::HashMap;

use jekyll_modootoday_core::{CrumbEntry, StringInterner};

pub(crate) fn compute_crumbs(
    url: &str,
    arena: &StringInterner,
    titles: &HashMap<u32, String>,
) -> Vec<CrumbEntry> {
    if url == "/" {
        return Vec::new();
    }
    let mut out = Vec::new();
    if let Some(home_id) = arena.lookup("/") {
        let title = titles.get(&home_id).cloned().unwrap_or_default();
        out.push(CrumbEntry {
            url: "/".to_owned(),
            title: if title.is_empty() {
                "Home".to_owned()
            } else {
                title
            },
        });
    }
    let segs: Vec<&str> = url
        .trim_matches('/')
        .split('/')
        .filter(|s| !s.is_empty() && *s != "index.html")
        .collect();
    if segs.len() > 1 {
        let mut acc = String::from("/");
        for seg in &segs[..segs.len() - 1] {
            acc.push_str(seg);
            acc.push('/');
            if acc == url {
                break;
            }
            if let Some(pid) = arena.lookup(&acc) {
                let title = titles.get(&pid).cloned().unwrap_or_default();
                out.push(CrumbEntry {
                    url: acc.clone(),
                    title: if title.is_empty() { acc.clone() } else { title },
                });
            }
        }
    }
    out
}
