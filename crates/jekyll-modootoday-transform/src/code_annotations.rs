//! Opt-in syntax-preserving code annotations matching `_includes/modootoday/markdown/code/*.html`.
//! Supports `++`, `--`, `highlight`, `focus`, `title:<label>`, `word:<term>`, and `code_line_numbers`.

use crate::code_directive::{match_line, render_entries, unwrap_cl, Directive};
use crate::code_word::escape_once;

const PRE_OPEN: &str = "<pre class=\"highlight";
const CODE_CLOSE: &str = "</code></pre>";

/// Applies code annotations only (backwards-compatible v2.15 entry point).
pub fn transform_code_annotations(html: &str) -> String {
    transform_code_dx(html, true, false)
}

/// Applies opt-in code annotations (`title:`, `word:`, `++`, `--`, `highlight`, `focus`)
/// and/or `mt-code-lines` line-number wrappers inside `<pre class="highlight"><code>...</code></pre>`.
pub fn transform_code_dx(html: &str, annotations: bool, line_numbers: bool) -> String {
    let want_annot = annotations && html.contains("[!code ");
    if (!want_annot && !line_numbers) || !html.contains(PRE_OPEN) {
        return html.to_owned();
    }
    let mut parts = html.split(PRE_OPEN);
    let mut out = String::with_capacity(html.len() + 64);
    if let Some(first) = parts.next() {
        out.push_str(first);
    }
    for chunk in parts {
        match transform_block(chunk, want_annot, line_numbers) {
            Some(t) => out.push_str(&t),
            None => {
                out.push_str(PRE_OPEN);
                out.push_str(chunk);
            }
        }
    }
    out
}

fn transform_block(chunk: &str, want_annot: bool, line_numbers: bool) -> Option<String> {
    let lead = *chunk.as_bytes().first()?;
    if lead != b'"' && lead != b' ' {
        return None;
    }
    let gt = chunk.find('>')?;
    let (pre_close, after_code) = (&chunk[..gt], chunk[gt + 1..].strip_prefix("<code>")?);
    let close_idx = after_code.find(CODE_CLOSE)?;
    let (body, tail) = (
        &after_code[..close_idx],
        &after_code[close_idx + CODE_CLOSE.len()..],
    );
    let (has_lines, has_focus) = (
        pre_close.contains("mt-code-lines"),
        pre_close.contains("mt-code-focus"),
    );
    let wrapped = body.contains("<span class=\"mt-cl");
    if want_annot && body.contains("[!code ") {
        let flags = (line_numbers, has_lines, has_focus, wrapped);
        if let Some(res) = apply_annot(pre_close, body, tail, flags) {
            return Some(res);
        }
    }
    if !line_numbers || (has_lines && wrapped) {
        return None;
    }
    let extra = if has_lines { "" } else { " mt-code-lines" };
    let out_body = if wrapped || body.is_empty() {
        body.to_owned()
    } else {
        let lines: Vec<(&str, &str)> = body
            .strip_suffix('\n')
            .unwrap_or(body)
            .split('\n')
            .map(|s| (s, ""))
            .collect();
        render_entries(&lines, &[], true, body.ends_with('\n'))
    };
    Some(format!(
        "{PRE_OPEN}{extra}{pre_close}><code>{out_body}{CODE_CLOSE}{tail}"
    ))
}

fn apply_annot(
    pre_close: &str,
    body: &str,
    tail: &str,
    (line_numbers, has_lines, has_focus, wrapped): (bool, bool, bool, bool),
) -> Option<String> {
    let lines_src = body.strip_suffix('\n').unwrap_or(body);
    let (mut any_match, mut any_line, mut any_focus) = (false, false, false);
    let (mut title, mut words, mut entries) = (None, Vec::<String>::new(), Vec::new());
    for (i, raw_line) in lines_src.split('\n').enumerate() {
        let (prev_cls, line) = if wrapped {
            unwrap_cl(raw_line)
        } else {
            ("", raw_line)
        };
        let (clean, dir) = match_line(line, i == 0);
        match dir {
            Directive::Title(lbl) => {
                (any_match, title) = (true, Some(escape_once(lbl)));
                if !clean.trim().is_empty() {
                    entries.push((clean, prev_cls));
                }
            }
            Directive::Word(w) => {
                any_match = true;
                let ew = escape_once(w);
                if !words.contains(&ew) {
                    words.push(ew);
                }
                if !clean.trim().is_empty() {
                    entries.push((clean, prev_cls));
                }
            }
            Directive::Line(cls, focus) => {
                (any_match, any_line) = (true, true);
                any_focus |= focus;
                entries.push((clean, cls));
            }
            Directive::None => entries.push((line, prev_cls)),
        }
    }
    if !any_match {
        return None;
    }
    words.sort_by_key(|w| std::cmp::Reverse(w.len()));
    let f = if any_focus && !has_focus {
        " mt-code-focus"
    } else {
        ""
    };
    let l = if line_numbers && !has_lines {
        " mt-code-lines"
    } else {
        ""
    };
    let title_html = title
        .map(|t| format!("<div class=\"mt-code-title\" role=\"presentation\">{t}</div>"))
        .unwrap_or_default();
    let wrap = wrapped || any_line || line_numbers;
    let out_body = render_entries(&entries, &words, wrap, body.ends_with('\n'));
    Some(format!(
        "{title_html}{PRE_OPEN}{l}{f}{pre_close}><code>{out_body}{CODE_CLOSE}{tail}"
    ))
}
