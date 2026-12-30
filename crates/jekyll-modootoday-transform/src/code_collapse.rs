//! Opt-in zero-JS `[!code collapse]` / `[!code collapse:<label>]` / `[!code collapse:end]` support
//! matching `_includes/modootoday/markdown/code/collapse.html`.

use crate::code_word::{escape_once, highlight_words};

pub(crate) const DEFAULT_LABEL: &str = "Expand code";
pub(crate) const MAX_DEPTH: usize = 8;

pub(crate) enum CollapseDir<'a> {
    Open(&'a str),
    End,
}

pub(crate) enum Row<'a> {
    Line(&'a str, &'a str),
    Open(String),
    Close,
}

pub(crate) fn wrap_plain_lines(body: &str) -> String {
    let rows: Vec<Row<'_>> = body
        .strip_suffix('\n')
        .unwrap_or(body)
        .split('\n')
        .map(|s| Row::Line(s, ""))
        .collect();
    render_rows(&rows, &[], true, body.ends_with('\n'), None)
}

pub(crate) fn parse_collapse(body: &str) -> Option<CollapseDir<'_>> {
    if body == "collapse" {
        return Some(CollapseDir::Open(DEFAULT_LABEL));
    }
    if body == "collapse:end" {
        return Some(CollapseDir::End);
    }
    let label = body.strip_prefix("collapse:")?.trim();
    (!label.is_empty()).then_some(CollapseDir::Open(label))
}

pub(crate) fn push_collapse<'a>(
    rows: &mut Vec<Row<'a>>,
    depth: &mut usize,
    dir: CollapseDir<'a>,
    raw_line: &'a str,
    prev_cls: &'a str,
) -> bool {
    match dir {
        CollapseDir::Open(lbl) if *depth < MAX_DEPTH => {
            *depth += 1;
            rows.push(Row::Open(escape_once(lbl)));
            true
        }
        CollapseDir::End if *depth > 0 => {
            *depth -= 1;
            rows.push(Row::Close);
            true
        }
        _ => {
            rows.push(Row::Line(raw_line, prev_cls));
            false
        }
    }
}

pub(crate) fn render_rows(
    rows: &[Row<'_>],
    words: &[String],
    wrap: bool,
    end_nl: bool,
    start_ln: Option<u32>,
) -> String {
    let mut out = String::new();
    let (mut depth, mut line_idx, mut need_nl, mut emitted) = (0usize, 0u32, false, false);
    for row in rows {
        match row {
            Row::Open(label) => {
                if need_nl {
                    out.push('\n');
                }
                out.push_str(
                    "<details class=\"mt-code-collapse\"><summary class=\"mt-code-collapse-btn\">",
                );
                out.push_str(label);
                out.push_str("</summary>");
                depth += 1;
                need_nl = false;
                emitted = true;
            }
            Row::Close => {
                out.push_str("</details>");
                depth = depth.saturating_sub(1);
                need_nl = true;
            }
            Row::Line(clean, cls) => {
                if need_nl {
                    out.push('\n');
                }
                if wrap {
                    out.push_str("<span class=\"mt-cl");
                    out.push_str(cls);
                    out.push('"');
                    if let Some(n) = start_ln {
                        out.push_str(&format!(" data-mt-ln=\"{}\"", n + line_idx));
                    }
                    out.push('>');
                }
                if words.is_empty() {
                    out.push_str(clean);
                } else {
                    out.push_str(&highlight_words(clean, words));
                }
                if wrap {
                    out.push_str("</span>");
                }
                line_idx += 1;
                need_nl = true;
                emitted = true;
            }
        }
    }
    for _ in 0..depth {
        out.push_str("</details>");
    }
    if end_nl && emitted {
        out.push('\n');
    }
    out
}
