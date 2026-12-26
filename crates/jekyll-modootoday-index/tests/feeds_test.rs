use jekyll_modootoday_index::{emit_feeds, FeedEntry, MAX_FEED_ENTRIES};

#[test]
fn emits_atom_json_feed_and_robots_with_baseurl_and_escaping() {
    let entries = vec![
        FeedEntry {
            title: "Alpha & \"Beta\" <1>".into(),
            url: "/docs/alpha/".into(),
            summary: "Summary with <tag> & \"quotes\"".into(),
            lastmod: "2026-12-01".into(),
        },
        FeedEntry {
            title: "Newer".into(),
            url: "/docs/newer/".into(),
            summary: String::new(),
            lastmod: "2026-12-20".into(),
        },
        FeedEntry {
            title: "Undated".into(),
            url: "/docs/undated/".into(),
            summary: "No date".into(),
            lastmod: String::new(),
        },
    ];
    let out = emit_feeds(
        "https://docs.example/",
        "/sub/",
        "My <Docs> & More",
        "ko",
        &entries,
    );
    assert_eq!(out.files.len(), 3);

    let (atom_name, atom) = &out.files[0];
    assert_eq!(atom_name, "feed.xml");
    assert!(atom.contains("xmlns=\"http://www.w3.org/2005/Atom\""));
    assert!(atom.contains("<title>My &lt;Docs&gt; &amp; More</title>"));
    assert!(atom.contains("<id>https://docs.example/sub/</id>"));
    assert!(atom.contains("<link href=\"https://docs.example/sub/feed.xml\" rel=\"self\"/>"));
    assert!(atom.contains("<updated>2026-12-20T00:00:00Z</updated>"));
    assert!(atom.contains("<title>Alpha &amp; &quot;Beta&quot; &lt;1&gt;</title>"));
    assert!(atom.contains("<summary>Summary with &lt;tag&gt; &amp; &quot;quotes&quot;</summary>"));
    assert!(atom.contains("<updated>1970-01-01T00:00:00Z</updated>"));
    // Newer entry appears before Alpha.
    assert!(atom.find("/docs/newer/").unwrap() < atom.find("/docs/alpha/").unwrap());
    assert!(atom.find("/docs/alpha/").unwrap() < atom.find("/docs/undated/").unwrap());

    let (json_name, json_str) = &out.files[1];
    assert_eq!(json_name, "feed.json");
    let v: serde_json::Value = serde_json::from_str(json_str).unwrap();
    assert_eq!(v["version"], "https://jsonfeed.org/version/1.1");
    assert_eq!(v["title"], "My <Docs> & More");
    assert_eq!(v["home_page_url"], "https://docs.example/sub/");
    assert_eq!(v["feed_url"], "https://docs.example/sub/feed.json");
    assert_eq!(v["language"], "ko");
    let items = v["items"].as_array().unwrap();
    assert_eq!(items.len(), 3);
    assert_eq!(items[0]["url"], "https://docs.example/sub/docs/newer/");
    assert_eq!(items[0]["date_modified"], "2026-12-20T00:00:00Z");
    assert!(items[0].get("summary").is_none());
    assert_eq!(items[1]["title"], "Alpha & \"Beta\" <1>");
    assert_eq!(items[1]["summary"], "Summary with <tag> & \"quotes\"");
    assert!(items[2].get("date_modified").is_none());

    let (robots_name, robots) = &out.files[2];
    assert_eq!(robots_name, "robots.txt");
    assert_eq!(
        robots,
        "User-agent: *\nAllow: /\n\nSitemap: https://docs.example/sub/sitemap.xml\n"
    );
}

#[test]
fn caps_feeds_at_50_entries_deterministically() {
    let entries: Vec<FeedEntry> = (0..75)
        .map(|i| FeedEntry {
            title: format!("Page {i:03}"),
            url: format!("/p/{i:03}/"),
            summary: String::new(),
            lastmod: format!("2026-10-{:02}", (i % 28) + 1),
        })
        .collect();
    let a = emit_feeds("https://example.com", "", "Docs", "en", &entries);
    let mut rev = entries;
    rev.reverse();
    let b = emit_feeds("https://example.com", "", "Docs", "en", &rev);
    assert_eq!(a, b);
    let v: serde_json::Value = serde_json::from_str(&a.files[1].1).unwrap();
    assert_eq!(v["items"].as_array().unwrap().len(), MAX_FEED_ENTRIES);
    assert_eq!(a.files[0].1.matches("<entry>").count(), MAX_FEED_ENTRIES);
}

#[test]
fn handles_empty_entries_cleanly() {
    let out = emit_feeds("https://example.com", "", "Empty", "en", &[]);
    assert!(out.files[0]
        .1
        .contains("<updated>1970-01-01T00:00:00Z</updated>"));
    let v: serde_json::Value = serde_json::from_str(&out.files[1].1).unwrap();
    assert_eq!(v["items"].as_array().unwrap().len(), 0);
}
