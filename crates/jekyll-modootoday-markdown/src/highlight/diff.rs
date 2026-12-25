use jekyll_modootoday_core::escape_html;

use super::push_span;

/// Highlights unified diff output using `.gd` (deletion), `.gi` (addition), and `.c` (headers).
pub(crate) fn highlight_diff(body: &str) -> String {
    let mut out = String::with_capacity(body.len().saturating_mul(2));
    for chunk in body.split_inclusive('\n') {
        let (line, nl) = match chunk.strip_suffix('\n') {
            Some(l) => (l, "\n"),
            None => (chunk, ""),
        };
        if line.starts_with("@@")
            || line.starts_with("diff ")
            || line.starts_with("index ")
            || line.starts_with("+++ ")
            || line.starts_with("--- ")
        {
            push_span(&mut out, "c", line);
        } else if line.starts_with('-') {
            push_span(&mut out, "gd", line);
        } else if line.starts_with('+') {
            push_span(&mut out, "gi", line);
        } else {
            out.push_str(&escape_html(line));
        }
        out.push_str(nl);
    }
    out
}
