use std::collections::BTreeMap;

use serde::Serialize;

use crate::search::{norm_base, sanitize_lang};

pub const VECTOR_DIM: usize = 64;

/// Borrowed document record used to emit deterministic Int8 search vector shards.
#[derive(Debug, Clone, Copy)]
pub struct VectorDocRef<'a> {
    pub url: &'a str,
    pub title: &'a str,
    pub text: &'a str,
    pub headings: &'a [String],
    pub lang: &'a str,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct VectorOutput {
    pub files: Vec<(String, String)>,
}

#[derive(Serialize)]
struct VectorShard {
    dim: usize,
    vocab: BTreeMap<String, u8>,
    docs: Vec<VectorRecord>,
}

#[derive(Serialize)]
struct VectorRecord {
    url: String,
    vec: Vec<i8>,
}

/// Emits deterministic Int8 hash-projection shards matching `hybrid.js`:
/// `search-vec.json` for `default_lang` and `{lang}/search-vec.json` for other languages.
pub fn emit_search_vectors_from_refs(
    default_lang: &str,
    baseurl: &str,
    docs: &[VectorDocRef<'_>],
) -> VectorOutput {
    let (def, base) = (sanitize_lang(default_lang), norm_base(baseurl));
    let mut by_lang: BTreeMap<String, Vec<VectorDocRef<'_>>> = BTreeMap::new();
    for &doc in docs {
        let lang = doc.lang.trim();
        let key = if lang.is_empty() {
            def.clone()
        } else {
            sanitize_lang(lang)
        };
        by_lang.entry(key).or_default().push(doc);
    }
    let mut files = Vec::with_capacity(by_lang.len().max(1));
    let def_json = by_lang.get(&def).map_or_else(
        || serialize_shard(&base, &[]),
        |d| serialize_shard(&base, d),
    );
    files.push(("search-vec.json".to_owned(), def_json));
    for (lang, group) in &by_lang {
        if lang != &def {
            files.push((
                format!("{lang}/search-vec.json"),
                serialize_shard(&base, group),
            ));
        }
    }
    VectorOutput { files }
}

fn serialize_shard(base: &str, group: &[VectorDocRef<'_>]) -> String {
    let mut sorted = group.to_vec();
    sorted.sort_by(|a, b| a.url.cmp(b.url));
    let (mut vocab, mut docs) = (BTreeMap::new(), Vec::with_capacity(sorted.len()));
    for doc in sorted {
        let mut weights = [0.0f64; VECTOR_DIM];
        accumulate(&mut weights, &mut vocab, doc.title, 4.0);
        for h in doc.headings {
            accumulate(&mut weights, &mut vocab, h, 2.5);
        }
        accumulate(&mut weights, &mut vocab, doc.text, 1.0);
        docs.push(VectorRecord {
            url: format!("{base}{}", doc.url),
            vec: quantize_i8(&weights),
        });
    }
    let shard = VectorShard {
        dim: VECTOR_DIM,
        vocab,
        docs,
    };
    serde_json::to_string(&shard)
        .unwrap_or_else(|_| format!("{{\"dim\":{VECTOR_DIM},\"vocab\":{{}},\"docs\":[]}}"))
}

fn accumulate(w: &mut [f64; VECTOR_DIM], vocab: &mut BTreeMap<String, u8>, text: &str, fw: f64) {
    for tok in tokenize(text) {
        let bucket = *vocab.entry(tok).or_insert_with_key(|k| fnv1a_bucket(k));
        w[usize::from(bucket)] += fw;
    }
}

fn quantize_i8(weights: &[f64; VECTOR_DIM]) -> Vec<i8> {
    let max_abs = weights.iter().fold(0.0f64, |m, &x| m.max(x.abs()));
    if max_abs <= 0.0 {
        return vec![0i8; VECTOR_DIM];
    }
    weights
        .iter()
        .map(|&x| ((x / max_abs) * 127.0).round().clamp(-127.0, 127.0) as i8)
        .collect()
}

fn fnv1a_bucket(token: &str) -> u8 {
    let mut h: u32 = 0x811c_9dc5;
    for b in token.as_bytes() {
        h = (h ^ u32::from(*b)).wrapping_mul(0x0100_0193);
    }
    (h as usize % VECTOR_DIM) as u8
}

fn tokenize(input: &str) -> Vec<String> {
    let (mut out, mut run) = (Vec::new(), String::new());
    let flush = |run: &mut String, out: &mut Vec<String>| {
        if !run.is_empty() {
            let cjk: Vec<char> = run.chars().filter(|&c| is_cjk(c)).collect();
            if cjk.len() != run.chars().count() {
                out.push(std::mem::take(run));
            }
            out.extend(cjk.into_iter().map(|c| c.to_string()));
            run.clear();
        }
    };
    for ch in input.chars().flat_map(char::to_lowercase) {
        if ch.is_alphanumeric() {
            run.push(ch);
        } else {
            flush(&mut run, &mut out);
        }
    }
    flush(&mut run, &mut out);
    out
}

fn is_cjk(c: char) -> bool {
    matches!(c, '\u{1100}'..='\u{11FF}' | '\u{3040}'..='\u{30FF}' | '\u{3130}'..='\u{318F}'
        | '\u{3400}'..='\u{4DBF}' | '\u{4E00}'..='\u{9FFF}' | '\u{AC00}'..='\u{D7AF}')
}
