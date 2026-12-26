use jekyll_modootoday_core::escape_html;
use serde_json::{json, Map, Value};

/// Maximum number of entries emitted in `feed.xml` and `feed.json`.
pub const MAX_FEED_ENTRIES: usize = 50;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FeedEntry {
    pub title: String,
    pub url: String,
    pub summary: String,
    pub lastmod: String,
}

/// Borrowed feed entry avoiding string clones on large sites.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct FeedEntryRef<'a> {
    pub title: &'a str,
    pub url: &'a str,
    pub summary: &'a str,
    pub lastmod: &'a str,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FeedsOutput {
    pub files: Vec<(String, String)>,
}

/// Emits deterministic `feed.xml` (Atom 1.0), `feed.json` (JSON Feed 1.1), and `robots.txt`.
pub fn emit_feeds(site: &str, base: &str, title: &str, lang: &str, e: &[FeedEntry]) -> FeedsOutput {
    let refs: Vec<_> = e
        .iter()
        .map(|x| FeedEntryRef {
            title: &x.title,
            url: &x.url,
            summary: &x.summary,
            lastmod: &x.lastmod,
        })
        .collect();
    emit_feeds_from_refs(site, base, title, lang, &refs)
}

/// Zero-clone variant of [`emit_feeds`] accepting borrowed entry slices.
pub fn emit_feeds_from_refs(
    site_url: &str,
    baseurl: &str,
    title: &str,
    lang: &str,
    entries: &[FeedEntryRef<'_>],
) -> FeedsOutput {
    let b = baseurl.trim().trim_matches('/').replace(['\r', '\n'], "");
    let root = site_url.trim_end_matches('/').replace(['\r', '\n'], "");
    let base = if b.is_empty() {
        root.into()
    } else {
        format!("{root}/{b}")
    };
    let mut sorted = entries.to_vec();
    sorted.sort_by(|a, b| b.lastmod.cmp(a.lastmod).then_with(|| a.url.cmp(b.url)));
    sorted.truncate(MAX_FEED_ENTRIES);
    let robots = format!("User-agent: *\nAllow: /\n\nSitemap: {base}/sitemap.xml\n");
    FeedsOutput {
        files: vec![
            ("feed.xml".into(), build_atom(&base, title, &sorted)),
            (
                "feed.json".into(),
                build_json_feed(&base, title, lang, &sorted),
            ),
            ("robots.txt".into(), robots),
        ],
    }
}

fn atom_date(raw: &str) -> String {
    let s = raw.trim();
    if s.is_empty() {
        return "1970-01-01T00:00:00Z".into();
    }
    let is_iso_date = s.len() == 10 && s.as_bytes()[4] == b'-' && s.as_bytes()[7] == b'-';
    if is_iso_date {
        format!("{s}T00:00:00Z")
    } else {
        s.into()
    }
}

fn abs_url(base: &str, url: &str) -> String {
    format!("{base}{}{url}", if url.starts_with('/') { "" } else { "/" })
}

fn et<'a>(e: &FeedEntryRef<'a>) -> &'a str {
    if e.title.is_empty() {
        e.url
    } else {
        e.title
    }
}

fn build_atom(base: &str, title: &str, entries: &[FeedEntryRef<'_>]) -> String {
    let upd = entries
        .first()
        .map_or_else(|| "1970-01-01T00:00:00Z".into(), |e| atom_date(e.lastmod));
    let home = escape_html(&format!("{base}/"));
    let self_u = escape_html(&format!("{base}/feed.xml"));
    let mut xml = format!(
        "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<feed xmlns=\"http://www.w3.org/2005/Atom\">\n  <title>{}</title>\n  <id>{home}</id>\n  <link href=\"{home}\" rel=\"alternate\"/>\n  <link href=\"{self_u}\" rel=\"self\"/>\n  <updated>{}</updated>\n",
        escape_html(title),
        escape_html(&upd)
    );
    for e in entries {
        let loc = escape_html(&abs_url(base, e.url));
        xml.push_str(&format!("  <entry>\n    <title>{}</title>\n    <id>{loc}</id>\n    <link href=\"{loc}\" rel=\"alternate\"/>\n    <updated>{}</updated>\n", escape_html(et(e)), escape_html(&atom_date(e.lastmod))));
        if !e.summary.is_empty() {
            xml.push_str(&format!(
                "    <summary>{}</summary>\n",
                escape_html(e.summary)
            ));
        }
        xml.push_str("  </entry>\n");
    }
    xml.push_str("</feed>\n");
    xml
}

fn build_json_feed(base: &str, title: &str, lang: &str, entries: &[FeedEntryRef<'_>]) -> String {
    let items: Vec<Value> = entries
        .iter()
        .map(|e| {
            let loc = abs_url(base, e.url);
            let mut m = Map::from_iter([
                ("id".into(), Value::String(loc.clone())),
                ("url".into(), Value::String(loc)),
                ("title".into(), Value::String(et(e).into())),
            ]);
            if !e.summary.is_empty() {
                m.insert("summary".into(), Value::String(e.summary.into()));
            }
            if !e.lastmod.is_empty() {
                m.insert("date_modified".into(), Value::String(atom_date(e.lastmod)));
            }
            Value::Object(m)
        })
        .collect();
    let doc = json!({
        "version": "https://jsonfeed.org/version/1.1", "title": title, "language": lang,
        "home_page_url": format!("{base}/"), "feed_url": format!("{base}/feed.json"), "items": items,
    });
    serde_json::to_string(&doc).unwrap_or_else(|_| "{}".into())
}
