use jekyll_modootoday_core::escape_html;

/// Sitemaps 0.9 maximum URLs per individual urlset file.
pub const SITEMAP_MAX_URLS: usize = 50_000;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SitemapEntry {
    pub url: String,
    pub lastmod: String,
}

/// Borrowed sitemap entry avoiding string clones on large sites.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SitemapEntryRef<'a> {
    pub url: &'a str,
    pub lastmod: &'a str,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SitemapOutput {
    pub files: Vec<(String, String)>,
    pub shard_count: usize,
}

/// Emits Sitemaps 0.9 XML. When `entries.len() > SITEMAP_MAX_URLS`, writes a
/// `<sitemapindex>` at `sitemap.xml` pointing to `sitemap-1.xml`, `sitemap-2.xml`, ...
pub fn emit_sitemaps(site_url: &str, entries: &[SitemapEntry]) -> SitemapOutput {
    let refs: Vec<SitemapEntryRef<'_>> = entries
        .iter()
        .map(|e| SitemapEntryRef {
            url: &e.url,
            lastmod: &e.lastmod,
        })
        .collect();
    emit_sitemaps_from_refs(site_url, &refs)
}

/// Zero-clone variant of [`emit_sitemaps`] accepting borrowed entry slices.
pub fn emit_sitemaps_from_refs(site_url: &str, entries: &[SitemapEntryRef<'_>]) -> SitemapOutput {
    let base = site_url.trim_end_matches('/');
    let mut sorted: Vec<SitemapEntryRef<'_>> = entries.to_vec();
    sorted.sort_by(|a, b| a.url.cmp(b.url));

    if sorted.len() <= SITEMAP_MAX_URLS {
        return SitemapOutput {
            files: vec![("sitemap.xml".to_owned(), build_urlset(base, &sorted))],
            shard_count: 1,
        };
    }

    let mut files = Vec::new();
    let mut index_xml = String::from(
        "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n\
         <sitemapindex xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n",
    );
    let mut shard_num = 0usize;
    for chunk in sorted.chunks(SITEMAP_MAX_URLS) {
        shard_num += 1;
        let name = format!("sitemap-{shard_num}.xml");
        let loc = escape_html(&format!("{base}/{name}"));
        index_xml.push_str(&format!("  <sitemap><loc>{loc}</loc></sitemap>\n"));
        files.push((name, build_urlset(base, chunk)));
    }
    index_xml.push_str("</sitemapindex>\n");
    files.insert(0, ("sitemap.xml".to_owned(), index_xml));
    SitemapOutput {
        files,
        shard_count: shard_num,
    }
}

fn build_urlset(base: &str, entries: &[SitemapEntryRef<'_>]) -> String {
    let mut xml = String::with_capacity(entries.len().saturating_mul(72).saturating_add(128));
    xml.push_str(
        "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n\
         <urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n",
    );
    for e in entries {
        let loc = escape_html(&format!("{base}{}", e.url));
        if e.lastmod.is_empty() {
            xml.push_str(&format!("  <url><loc>{loc}</loc></url>\n"));
        } else {
            let lm = escape_html(e.lastmod);
            xml.push_str(&format!(
                "  <url><loc>{loc}</loc><lastmod>{lm}</lastmod></url>\n"
            ));
        }
    }
    xml.push_str("</urlset>\n");
    xml
}
