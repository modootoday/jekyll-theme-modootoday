//! Opt-in syntax-preserving code annotations matching `_includes/modootoday/markdown/code-annotations.html`.
//! Linear single-pass scan over lines inside `<pre class="highlight"><code>...</code></pre>`.

const PRE_OPEN: &str = "<pre class=\"highlight";
const CODE_CLOSE: &str = "</code></pre>";
const ROUGE_C: &str = "<span class=\"c";

/// Wraps lines in `<pre class="highlight"><code>...</code></pre>` blocks containing valid
/// trailing markers (`[!code ++]`, `[!code --]`, `[!code highlight]`, `[!code focus]`)
/// and strips only the marker comment while preserving syntax tokens on the line.
pub fn transform_code_annotations(html: &str) -> String {
    if !html.contains("[!code ") || !html.contains(PRE_OPEN) {
        return html.to_owned();
    }
    let mut parts = html.split(PRE_OPEN);
    let mut out = String::with_capacity(html.len() + 64);
    if let Some(first) = parts.next() {
        out.push_str(first);
    }
    for chunk in parts {
        match transform_block(chunk) {
            Some(t) => out.push_str(&t),
            None => {
                out.push_str(PRE_OPEN);
                out.push_str(chunk);
            }
        }
    }
    out
}

fn transform_block(chunk: &str) -> Option<String> {
    let lead = *chunk.as_bytes().first()?;
    if lead != b'"' && lead != b' ' {
        return None;
    }
    let gt = chunk.find('>')?;
    let (pre_close, after_code) = (&chunk[..gt], chunk[gt + 1..].strip_prefix("<code>")?);
    let close_idx = after_code.find(CODE_CLOSE)?;
    let body = &after_code[..close_idx];
    if !body.contains("[!code ") {
        return None;
    }
    let tail = &after_code[close_idx + CODE_CLOSE.len()..];
    let end_nl = body.ends_with('\n');
    let lines_src = body.strip_suffix('\n').unwrap_or(body);
    let (mut any_match, mut any_focus) = (false, false);
    let mut out_body = String::with_capacity(body.len() + 64);
    for (i, line) in lines_src.split('\n').enumerate() {
        if i > 0 {
            out_body.push('\n');
        }
        let (clean, cls, is_focus) = match_line(line);
        any_match |= !cls.is_empty();
        any_focus |= is_focus;
        out_body.push_str("<span class=\"mt-cl");
        out_body.push_str(cls);
        out_body.push_str("\">");
        out_body.push_str(clean);
        out_body.push_str("</span>");
    }
    if !any_match {
        return None;
    }
    if end_nl {
        out_body.push('\n');
    }
    let focus_cls = if any_focus { " mt-code-focus" } else { "" };
    Some(format!(
        "{PRE_OPEN}{focus_cls}{pre_close}><code>{out_body}{CODE_CLOSE}{tail}"
    ))
}

fn match_line(line: &str) -> (&str, &'static str, bool) {
    if !line.contains("[!code ") {
        return (line, "", false);
    }
    let t = line.trim_end();
    match_rouge_comment(t)
        .or_else(|| match_plain_comment(t))
        .unwrap_or((line, "", false))
}

fn marker_class(tok: &str) -> Option<(&'static str, bool)> {
    match tok {
        "++" => Some((" mt-cl-add", false)),
        "--" => Some((" mt-cl-del", false)),
        "highlight" => Some((" mt-cl-hl", false)),
        "focus" => Some((" mt-cl-focus", true)),
        _ => None,
    }
}

fn match_rouge_comment(t: &str) -> Option<(&str, &'static str, bool)> {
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
    let core = strip_delims(inner.trim())?;
    let tok = core.strip_prefix("[!code ")?.strip_suffix(']')?;
    let (cls, is_focus) = marker_class(tok)?;
    Some((t[..idx].trim_end(), cls, is_focus))
}

fn strip_delims(s: &str) -> Option<&str> {
    let inner = s
        .strip_prefix("//")
        .or_else(|| s.strip_prefix("--"))
        .or_else(|| s.strip_prefix('#'))
        .or_else(|| s.strip_prefix("/*").and_then(|x| x.strip_suffix("*/")))
        .or_else(|| {
            s.strip_prefix("&lt;!--")
                .and_then(|x| x.strip_suffix("--&gt;"))
        })
        .or_else(|| s.strip_prefix("<!--").and_then(|x| x.strip_suffix("-->")))?;
    Some(inner.trim())
}

fn match_plain_comment(t: &str) -> Option<(&str, &'static str, bool)> {
    let idx = t.rfind("[!code ")?;
    let am = &t[idx + 7..];
    let end_b = am.find(']')?;
    let (cls, is_focus) = marker_class(&am[..end_b])?;
    let after = am[end_b + 1..].trim();
    let bef = t[..idx].trim_end();
    let pfx = match after {
        "" if bef.ends_with("//") || bef.ends_with("--") => 2,
        "" if bef.ends_with('#') => 1,
        "*/" if bef.ends_with("/*") => 2,
        "--&gt;" if bef.ends_with("&lt;!--") => 7,
        "-->" if bef.ends_with("<!--") => 4,
        _ => return None,
    };
    Some((bef[..bef.len() - pfx].trim_end(), cls, is_focus))
}
