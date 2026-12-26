use std::collections::BTreeMap;

/// Parsed YAML front matter subset needed for indexing and streaming rendering.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct PageMeta {
    pub title: String,
    pub description: String,
    pub layout: String,
    pub permalink: String,
    pub lang: String,
    pub lastmod: String,
    pub backlinks: bool,
    pub sitemap: bool,
    pub search: bool,
    pub draft: bool,
    pub published: bool,
    pub noindex: bool,
    pub fields: BTreeMap<String, String>,
}

/// Splits optional YAML front matter (`---`) from body without risking anchor bombs.
pub fn parse_front_matter(raw: &str) -> (PageMeta, &str) {
    let mut meta = PageMeta {
        backlinks: true,
        sitemap: true,
        search: true,
        published: true,
        ..PageMeta::default()
    };
    let text = raw.strip_prefix('\u{feff}').unwrap_or(raw);
    let Some(after_open) = text
        .strip_prefix("---\n")
        .or_else(|| text.strip_prefix("---\r\n"))
    else {
        return (meta, text);
    };
    let mut offset = 0usize;
    let mut found = None;
    for line in after_open.split_inclusive('\n') {
        let trimmed = line.trim_end_matches(['\r', '\n']);
        if trimmed == "---" || trimmed == "..." {
            found = Some((&after_open[..offset], &after_open[offset + line.len()..]));
            break;
        }
        offset += line.len();
    }
    let Some((yaml, body)) = found else {
        return (meta, text);
    };
    for line in yaml.lines() {
        let t = line.trim();
        if t.is_empty() || t.starts_with('#') || line.starts_with([' ', '\t']) {
            continue;
        }
        let Some((k, v)) = t.split_once(':') else {
            continue;
        };
        let key = k.trim();
        let val = unquote(v.trim());
        match key {
            "title" => meta.title = val.clone(),
            "description" => meta.description = val.clone(),
            "layout" => meta.layout = val.clone(),
            "permalink" => meta.permalink = val.clone(),
            "lang" => meta.lang = val.clone(),
            "last_modified_at" | "lastmod" | "date" => {
                if meta.lastmod.is_empty() {
                    meta.lastmod = val.clone();
                }
            }
            "backlinks" => meta.backlinks = val != "false",
            "sitemap" => meta.sitemap = val != "false",
            "search" => meta.search = val != "false",
            "draft" => meta.draft = val == "true",
            "published" => meta.published = val != "false",
            "noindex" => meta.noindex = val == "true",
            _ => {}
        }
        meta.fields.insert(key.to_owned(), val);
    }
    (meta, body)
}

fn unquote(val: &str) -> String {
    let bytes = val.as_bytes();
    if let Some(&q) = bytes.first().filter(|&&b| b == b'"' || b == b'\'') {
        let mut out = String::with_capacity(val.len());
        let mut chars = val[1..].chars().peekable();
        let mut closed = false;
        while let Some(ch) = chars.next() {
            if ch == '\\' {
                match chars.peek().copied() {
                    Some(n @ ('"' | '\'' | '\\')) => {
                        chars.next();
                        out.push(n);
                    }
                    _ => out.push(ch),
                }
            } else if ch == q as char {
                if q == b'\'' && chars.peek() == Some(&'\'') {
                    chars.next();
                    out.push('\'');
                } else {
                    closed = true;
                    break;
                }
            } else {
                out.push(ch);
            }
        }
        if closed {
            let rest = chars.collect::<String>();
            let rtrim = rest.trim();
            if rtrim.is_empty() || rtrim.starts_with('#') {
                return out;
            }
        }
    }
    strip_inline_comment(val).trim().to_owned()
}

fn strip_inline_comment(val: &str) -> &str {
    let mut prev_ws = true;
    for (i, ch) in val.char_indices() {
        if ch == '#' && prev_ws {
            return &val[..i];
        }
        prev_ws = ch.is_whitespace();
    }
    val
}
