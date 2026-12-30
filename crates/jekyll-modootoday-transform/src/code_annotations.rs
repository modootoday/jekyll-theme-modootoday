//! Opt-in syntax-preserving code annotations matching `_includes/modootoday/markdown/code/*.html`.
//! Supports `++`, `--`, `highlight`, `focus`, `title:<label>`, `word:<term>`, `start:<n>`, and `code_line_numbers`.

use crate::code_collapse::{push_collapse, render_rows, wrap_plain_lines, Row};
use crate::code_directive::{match_line, unwrap_cl, Directive};
use crate::code_word::escape_once;

const PRE_OPEN: &str = "<pre class=\"highlight";
const CODE_CLOSE: &str = "</code></pre>";

/// Applies code annotations only (backwards-compatible v2.15 entry point).
pub fn transform_code_annotations(html: &str) -> String {
    transform_code_dx(html, true, false)
}

/// Applies opt-in code annotations (`title:`, `word:`, `start:`, `++`, `--`, `highlight`, `focus`)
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
        if let Some(res) = apply_annot(
            pre_close,
            body,
            tail,
            (line_numbers, has_lines, has_focus, wrapped),
        ) {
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
        wrap_plain_lines(body)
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
    let (mut any_match, mut any_line, mut any_focus, mut in_lead) = (false, false, false, true);
    let (mut title, mut start_ln, mut words, mut rows, mut depth) =
        (None, None, Vec::new(), Vec::new(), 0usize);
    for raw_line in lines_src.split('\n') {
        let (prev_cls, line) = if wrapped {
            unwrap_cl(raw_line)
        } else {
            ("", raw_line)
        };
        let (clean, dir) = match_line(line, in_lead);
        match dir {
            Directive::Title(lbl) if title.is_none() => {
                (any_match, title) = (true, Some(escape_once(lbl)))
            }
            Directive::Start(n) if start_ln.is_none() => (any_match, start_ln) = (true, Some(n)),
            Directive::Word(w) => {
                any_match = true;
                let ew = escape_once(w);
                if !words.contains(&ew) {
                    words.push(ew);
                }
            }
            Directive::Line(cls, focus) => {
                (any_match, any_line, in_lead) = (true, true, false);
                any_focus |= focus;
                rows.push(Row::Line(clean, cls));
                continue;
            }
            Directive::Collapse(c) => {
                in_lead = false;
                any_match |= push_collapse(&mut rows, &mut depth, c, line, prev_cls);
                continue;
            }
            _ => {
                in_lead = false;
                rows.push(Row::Line(line, prev_cls));
                continue;
            }
        }
        if !clean.trim().is_empty() {
            in_lead = false;
            rows.push(Row::Line(clean, prev_cls));
        }
    }
    if !any_match {
        return None;
    }
    words.sort_by_key(|w| std::cmp::Reverse(w.len()));
    let wrap = wrapped || any_line || line_numbers || start_ln.is_some();
    let out_body = render_rows(&rows, &words, wrap, body.ends_with('\n'), start_ln);
    let fl = crate::code_directive::block_flags(
        any_focus,
        has_focus,
        line_numbers || start_ln.is_some(),
        has_lines,
    );
    let th = title.map_or_else(String::new, |t| {
        format!("<div class=\"mt-code-title\" role=\"presentation\">{t}</div>")
    });
    Some(format!(
        "{th}{PRE_OPEN}{fl}{pre_close}><code>{out_body}{CODE_CLOSE}{tail}"
    ))
}
