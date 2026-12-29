//! Linear parser for trailing or comment-only `[!code ...]` directives (plain or Rouge).

pub(crate) enum Directive<'a> {
    None,
    Line(&'static str, bool),
    Title(&'a str),
    Word(&'a str),
}

const ROUGE_C: &str = "<span class=\"c";

pub(crate) fn match_line(line: &str, is_first: bool) -> (&str, Directive<'_>) {
    if !line.contains("[!code ") {
        return (line, Directive::None);
    }
    let t = line.trim_end();
    match_rouge(t, is_first)
        .or_else(|| match_plain(t, is_first))
        .unwrap_or((line, Directive::None))
}

fn parse_directive(core: &str, is_first: bool) -> Option<Directive<'_>> {
    match core {
        "[!code ++]" => Some(Directive::Line(" mt-cl-add", false)),
        "[!code --]" => Some(Directive::Line(" mt-cl-del", false)),
        "[!code highlight]" => Some(Directive::Line(" mt-cl-hl", false)),
        "[!code focus]" => Some(Directive::Line(" mt-cl-focus", true)),
        _ => {
            if let Some(rest) = core
                .strip_prefix("[!code title:")
                .and_then(|s| s.strip_suffix(']'))
            {
                let lbl = rest.trim();
                return (is_first && !lbl.is_empty()).then_some(Directive::Title(lbl));
            }
            if let Some(rest) = core
                .strip_prefix("[!code word:")
                .and_then(|s| s.strip_suffix(']'))
            {
                let term = rest.trim();
                return (!term.is_empty()).then_some(Directive::Word(term));
            }
            None
        }
    }
}

fn match_rouge(t: &str, is_first: bool) -> Option<(&str, Directive<'_>)> {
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
    Some((t[..idx].trim_end(), parse_directive(core, is_first)?))
}

fn match_plain(t: &str, is_first: bool) -> Option<(&str, Directive<'_>)> {
    let idx = t.rfind("[!code ")?;
    let am = &t[idx..];
    let bef = t[..idx].trim_end();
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
    Some((
        bef[..bef.len() - pfx].trim_end(),
        parse_directive(core, is_first)?,
    ))
}

pub(crate) fn unwrap_cl(line: &str) -> (&str, &str) {
    if let (Some(rest), Some(stripped)) = (
        line.strip_prefix("<span class=\"mt-cl"),
        line.strip_suffix("</span>"),
    ) {
        if let Some(gt) = rest.find('>') {
            let start = line.len() - rest.len() + gt + 1;
            if start <= stripped.len() {
                let cls = rest[..gt].strip_suffix('"').unwrap_or(&rest[..gt]);
                return (cls, &stripped[start..]);
            }
        }
    }
    ("", line)
}

pub(crate) fn render_entries(
    entries: &[(&str, &str)],
    words: &[String],
    wrap: bool,
    end_nl: bool,
) -> String {
    let mut out = String::new();
    for (i, (clean, cls)) in entries.iter().enumerate() {
        if i > 0 {
            out.push('\n');
        }
        if wrap {
            out.push_str("<span class=\"mt-cl");
            out.push_str(cls);
            out.push_str("\">");
        }
        out.push_str(&if words.is_empty() {
            (*clean).to_owned()
        } else {
            crate::code_word::highlight_words(clean, words)
        });
        if wrap {
            out.push_str("</span>");
        }
    }
    if end_nl && !entries.is_empty() {
        out.push('\n');
    }
    out
}
