use super::SiteDefaults;

pub(super) fn start_sec(o: &mut SiteDefaults, sec: u8, rt: &str, v: &str) -> (u8, usize) {
    let rf = strip_inline_comment(rt);
    if let Some(inner) = rf.strip_prefix('{').and_then(|s| s.strip_suffix('}')) {
        for pair in crate::build_cfg::split_inline_csv(inner) {
            if let Some((sk, sv)) = pair.split_once(':') {
                let sv_t = sv.trim();
                apply_kv(o, sec, sk.trim(), sv_t, &clean_scalar(sv_t));
            }
        }
        return (0, 0);
    }
    if v.is_empty() {
        (sec, 0)
    } else {
        (0, 0)
    }
}

pub(super) fn apply_kv(o: &mut SiteDefaults, sec: u8, key: &str, rt: &str, v: &str) -> u8 {
    match (sec, key) {
        (1, "action") if !v.is_empty() => o.subscribe_action = Some(v.to_owned()),
        (1, "method") if !v.is_empty() => o.subscribe_method = Some(v.to_owned()),
        (1, "field") if !v.is_empty() => o.subscribe_field = Some(v.to_owned()),
        (2, "repo") if !v.is_empty() => o.doc_feedback_repo = Some(v.to_owned()),
        (2, "url") if !v.is_empty() => o.doc_feedback_url = Some(v.to_owned()),
        (2, "labels") => return assign_list(&mut o.doc_feedback_labels, rt, v, 1),
        (3, "open_in") => return assign_list(&mut o.open_in, rt, v, 2),
        _ => {}
    }
    0
}

fn assign_list(dst: &mut Vec<String>, rt: &str, v: &str, id: u8) -> u8 {
    let rf = strip_inline_comment(rt);
    let Some(inner) = rf.strip_prefix('[').and_then(|s| s.strip_suffix(']')) else {
        return if v.is_empty() { id } else { 0 };
    };
    *dst = crate::build_cfg::split_inline_csv(inner)
        .into_iter()
        .map(clean_scalar)
        .filter(|s| !s.is_empty())
        .collect();
    0
}

fn strip_inline_comment(raw: &str) -> &str {
    let (mut q, mut esc) = (None::<char>, false);
    for (i, ch) in raw.char_indices() {
        if esc {
            esc = false;
        } else if q == Some('"') && ch == '\\' {
            esc = true;
        } else if q.is_some() {
            q = q.filter(|&c| c != ch);
        } else if matches!(ch, '"' | '\'') {
            q = Some(ch);
        } else if ch == '#' && i > 0 && raw.as_bytes()[i - 1].is_ascii_whitespace() {
            return raw[..i].trim();
        }
    }
    raw.trim()
}

pub(super) fn parse_bool(s: &str) -> Option<bool> {
    match s.to_ascii_lowercase().as_str() {
        "true" => Some(true),
        "false" => Some(false),
        _ => None,
    }
}

pub(super) fn clean_scalar(raw: &str) -> String {
    let s = raw.trim();
    if let Some(q) = ['"', '\''].into_iter().find(|&q| s.starts_with(q)) {
        let (mut out, mut esc) = (String::new(), false);
        for ch in s[1..].chars() {
            match (esc, q == '"' && ch == '\\', ch == q) {
                (true, _, _) => {
                    out.push(ch);
                    esc = false;
                }
                (false, true, _) => esc = true,
                (false, false, true) => break,
                _ => out.push(ch),
            }
        }
        return out;
    }
    let end = s
        .char_indices()
        .find(|&(i, c)| c == '#' && i > 0 && s.as_bytes()[i - 1].is_ascii_whitespace())
        .map_or(s.len(), |(i, _)| i);
    s[..end].trim().to_owned()
}
