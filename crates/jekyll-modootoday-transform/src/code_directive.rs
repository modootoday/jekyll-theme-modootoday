//! Linear parser for trailing or comment-only `[!code ...]` directives (plain or Rouge).

use crate::code_collapse::{parse_collapse, CollapseDir};

pub(crate) enum Directive<'a> {
    None,
    Line(&'static str, bool),
    Title(&'a str),
    Word(&'a str),
    Start(u32),
    Collapse(CollapseDir<'a>),
}

const ROUGE_C: &str = "<span class=\"c";

pub(crate) fn match_line(line: &str, is_lead: bool) -> (&str, Directive<'_>) {
    if !line.contains("[!code ") {
        return (line, Directive::None);
    }
    let t = line.trim_end();
    match_rouge(t, is_lead)
        .or_else(|| match_plain(t, is_lead))
        .unwrap_or((line, Directive::None))
}

fn parse_directive(core: &str, is_lead: bool, comment_only: bool) -> Option<Directive<'_>> {
    match core {
        "[!code ++]" => Some(Directive::Line(" mt-cl-add", false)),
        "[!code --]" => Some(Directive::Line(" mt-cl-del", false)),
        "[!code highlight]" => Some(Directive::Line(" mt-cl-hl", false)),
        "[!code focus]" => Some(Directive::Line(" mt-cl-focus", true)),
        _ => {
            let body = core.strip_prefix("[!code ")?.strip_suffix(']')?;
            if comment_only {
                if let Some(c) = parse_collapse(body) {
                    return Some(Directive::Collapse(c));
                }
            }
            if let Some(rest) = body.strip_prefix("title:").map(str::trim) {
                return (is_lead && !rest.is_empty()).then_some(Directive::Title(rest));
            }
            if let Some(rest) = body.strip_prefix("word:").map(str::trim) {
                return (!rest.is_empty()).then_some(Directive::Word(rest));
            }
            let s = body.strip_prefix("start:")?.trim();
            let ok = is_lead && !s.starts_with('0') && s.bytes().all(|b| b.is_ascii_digit());
            let n: u32 = ok.then(|| s.parse().ok()).flatten()?;
            (1..=999_999).contains(&n).then_some(Directive::Start(n))
        }
    }
}

fn match_rouge(t: &str, is_lead: bool) -> Option<(&str, Directive<'_>)> {
    let without_end = t.strip_suffix("</span>")?;
    let idx = without_end.rfind(ROUGE_C)?;
    let rest = &without_end[idx + ROUGE_C.len()..];
    let inner = rest.strip_prefix("\">").or_else(|| {
        ["1\">", "m\">", "s\">", "d\">", "p\">", "h\">"]
            .iter()
            .any(|p| rest.starts_with(p))
            .then(|| &rest[3..])
    })?;
    if inner.contains("</span>") {
        return None;
    }
    let s = inner.trim();
    let core = s
        .strip_prefix("//")
        .or_else(|| s.strip_prefix("--"))
        .or_else(|| s.strip_prefix('#'))
        .or_else(|| s.strip_prefix("/*").and_then(|x| x.strip_suffix("*/")))
        .or_else(|| {
            s.strip_prefix("&lt;!--")
                .and_then(|x| x.strip_suffix("--&gt;"))
        })
        .or_else(|| s.strip_prefix("<!--").and_then(|x| x.strip_suffix("-->")))?
        .trim();
    let clean = t[..idx].trim_end();
    Some((clean, parse_directive(core, is_lead, clean.is_empty())?))
}

fn match_plain(t: &str, is_lead: bool) -> Option<(&str, Directive<'_>)> {
    let idx = t.rfind("[!code ")?;
    let (am, bef) = (&t[idx..], t[..idx].trim_end());
    let (core, pfx) = if let Some(s) = am.strip_suffix("*/") {
        (s.trim_end(), bef.ends_with("/*").then_some(2)?)
    } else if let Some(s) = am.strip_suffix("--&gt;") {
        (s.trim_end(), bef.ends_with("&lt;!--").then_some(7)?)
    } else if let Some(s) = am.strip_suffix("-->") {
        (s.trim_end(), bef.ends_with("<!--").then_some(4)?)
    } else if bef.ends_with("//") || bef.ends_with("--") {
        (am, 2)
    } else if bef.ends_with('#') {
        (am, 1)
    } else {
        return None;
    };
    let clean = bef[..bef.len() - pfx].trim_end();
    Some((clean, parse_directive(core, is_lead, clean.is_empty())?))
}

pub(crate) fn unwrap_cl(line: &str) -> (&str, &str) {
    let Some(rest) = line.strip_prefix("<span class=\"mt-cl") else {
        return ("", line);
    };
    let Some(stripped) = line.strip_suffix("</span>") else {
        return ("", line);
    };
    let Some(gt) = rest.find('>') else {
        return ("", line);
    };
    let start = line.len() - rest.len() + gt + 1;
    if start > stripped.len() {
        return ("", line);
    }
    (
        rest[..gt].split('"').next().unwrap_or(""),
        &stripped[start..],
    )
}

pub(crate) fn block_flags(
    any_focus: bool,
    has_focus: bool,
    want_lines: bool,
    has_lines: bool,
) -> &'static str {
    match (want_lines && !has_lines, any_focus && !has_focus) {
        (true, true) => " mt-code-lines mt-code-focus",
        (true, false) => " mt-code-lines",
        (false, true) => " mt-code-focus",
        (false, false) => "",
    }
}
