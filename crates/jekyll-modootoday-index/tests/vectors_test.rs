use jekyll_modootoday_index::llms::{emit_llms_shards_with_baseurl, LlmsEntryRef};
use jekyll_modootoday_index::{
    emit_search_vectors_from_refs, parse_front_matter, VectorDocRef, VECTOR_DIM,
};

#[test]
fn front_matter_flags_inline_comments_and_escaped_quotes() {
    let raw = "---\n\
title: \"Say \\\"hi\\\" # keep\" # inline\n\
description: 'It\\'s ok' # trailing\n\
layout: doc # doc layout\n\
draft: true # skip draft\n\
published: false # hidden\n\
noindex: true # robots\n\
lang: C# # hash inside token\n\
---\nBody\n";
    let (meta, body) = parse_front_matter(raw);
    assert_eq!(meta.title, "Say \"hi\" # keep");
    assert_eq!(meta.description, "It's ok");
    assert_eq!(meta.layout, "doc");
    assert!(meta.draft);
    assert!(!meta.published);
    assert!(meta.noindex);
    assert_eq!(meta.lang, "C#");
    assert_eq!(body, "Body\n");

    let (defaults, _) = parse_front_matter("---\ntitle: Plain\n---\n");
    assert!(!defaults.draft);
    assert!(defaults.published);
    assert!(!defaults.noindex);
    assert!(defaults.backlinks);
    assert!(defaults.sitemap);
    assert!(defaults.search);

    let (doubled, _) = parse_front_matter("---\ntitle: 'It''s doubled'\n---\n");
    assert_eq!(doubled.title, "It's doubled");
}

#[test]
fn llms_full_respects_baseurl_and_url_sorting() {
    let entries = [
        LlmsEntryRef {
            title: "Zed",
            url: "/z/",
            description: "Last page",
            section: "docs",
        },
        LlmsEntryRef {
            title: "Alpha",
            url: "/a/",
            description: "First page",
            section: "docs",
        },
    ];
    let out = emit_llms_shards_with_baseurl("My Docs", "/sub/", &entries, 10);
    assert!(out.included_full);
    assert_eq!(out.files[0].0, "llms.txt");
    assert_eq!(out.files[1].0, "llms-full.txt");
    assert_eq!(
        out.files[1].1,
        "# My Docs\n\n## Alpha\nURL: /sub/a/\n\nFirst page\n\n## Zed\nURL: /sub/z/\n\nLast page\n\n"
    );
}

#[test]
fn vectors_emit_deterministic_int8_shards_per_lang() {
    let h_en = vec!["Setup".to_owned()];
    let h_ko = vec!["설치".to_owned()];
    let docs = [
        VectorDocRef {
            url: "/z/",
            title: "Guide",
            text: "rust search fast",
            headings: &h_en,
            lang: "en",
        },
        VectorDocRef {
            url: "/a/",
            title: "Intro",
            text: "hello world",
            headings: &[],
            lang: "",
        },
        VectorDocRef {
            url: "/ko/guide/",
            title: "가이드",
            text: "검색 엔진",
            headings: &h_ko,
            lang: "KO",
        },
    ];

    let first = emit_search_vectors_from_refs("en", "/docs/", &docs);
    let second = emit_search_vectors_from_refs("en", "/docs/", &docs);
    assert_eq!(first, second);

    let names: Vec<&str> = first.files.iter().map(|(n, _)| n.as_str()).collect();
    assert_eq!(names, vec!["search-vec.json", "ko/search-vec.json"]);

    let en: serde_json::Value = serde_json::from_str(&first.files[0].1).unwrap();
    assert_eq!(en["dim"], VECTOR_DIM);
    assert_eq!(en["docs"][0]["url"], "/docs/a/");
    assert_eq!(en["docs"][1]["url"], "/docs/z/");
    assert_eq!(en["docs"][0]["vec"].as_array().unwrap().len(), VECTOR_DIM);

    let vocab = en["vocab"].as_object().unwrap();
    let keys: Vec<&String> = vocab.keys().collect();
    let mut sorted_keys = keys.clone();
    sorted_keys.sort();
    assert_eq!(keys, sorted_keys);
    assert!(vocab.contains_key("guide"));
    assert!(vocab.contains_key("setup"));
    assert!(vocab.contains_key("rust"));
    for bucket in vocab.values() {
        let b = bucket.as_u64().unwrap();
        assert!(b < VECTOR_DIM as u64);
    }

    let z_vec: Vec<i64> = en["docs"][1]["vec"]
        .as_array()
        .unwrap()
        .iter()
        .map(|v| v.as_i64().unwrap())
        .collect();
    assert!(z_vec.iter().all(|&v| (-127..=127).contains(&v)));
    let guide_bucket = vocab["guide"].as_u64().unwrap() as usize;
    let rust_bucket = vocab["rust"].as_u64().unwrap() as usize;
    if guide_bucket != rust_bucket {
        assert!(z_vec[guide_bucket] > z_vec[rust_bucket]);
    }
    assert!(z_vec[guide_bucket] > 0);

    let ko: serde_json::Value = serde_json::from_str(&first.files[1].1).unwrap();
    assert_eq!(ko["docs"][0]["url"], "/docs/ko/guide/");
    let ko_vocab = ko["vocab"].as_object().unwrap();
    assert!(ko_vocab.contains_key("가"));
    assert!(ko_vocab.contains_key("설"));
}

#[test]
fn vectors_empty_default_and_zero_doc_are_valid() {
    let docs = [VectorDocRef {
        url: "/empty/",
        title: "",
        text: "!!!",
        headings: &[],
        lang: "en",
    }];
    let out = emit_search_vectors_from_refs("en", "", &docs);
    assert_eq!(out.files.len(), 1);
    let parsed: serde_json::Value = serde_json::from_str(&out.files[0].1).unwrap();
    assert_eq!(parsed["dim"], VECTOR_DIM);
    assert!(parsed["vocab"].as_object().unwrap().is_empty());
    let vec = parsed["docs"][0]["vec"].as_array().unwrap();
    assert_eq!(vec.len(), VECTOR_DIM);
    assert!(vec.iter().all(|v| v.as_i64() == Some(0)));

    let empty = emit_search_vectors_from_refs("en", "", &[]);
    assert_eq!(empty.files[0].0, "search-vec.json");
    let e_json: serde_json::Value = serde_json::from_str(&empty.files[0].1).unwrap();
    assert_eq!(e_json["docs"].as_array().unwrap().len(), 0);
}
