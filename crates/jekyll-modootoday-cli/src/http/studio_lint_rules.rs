use super::studio_diag::StudioDiagnostic;
use super::studio_lint::{has_dyn_hero_key, has_unsafe_md_link, strip_inline_code};

fn raw_open_pos(s: &str) -> Option<usize> {
    s.find("{% raw %}")
        .map(|p| p + 9)
        .or_else(|| s.find("{%- raw -%}").map(|p| p + 11))
}

fn has_raw_close(s: &str) -> bool {
    s.contains("{% endraw %}") || s.contains("{%- endraw -%}")
}

pub(crate) fn lint_markdown(rel: &str, text: &str, out: &mut Vec<StudioDiagnostic>) {
    let push = |out: &mut Vec<StudioDiagnostic>, rule: &str, sev: &str, line: usize, msg: &str| {
        out.push(StudioDiagnostic {
            rule: rule.to_owned(),
            severity: sev.to_owned(),
            file: rel.to_owned(),
            line,
            message: msg.to_owned(),
            source: "md-components".to_owned(),
        });
    };
    let (mut in_fm, mut in_hero, mut in_raw, mut fence) =
        (false, false, false, None::<(char, usize, usize)>);
    for (idx, line) in text.lines().enumerate() {
        let (ln, t) = (idx + 1, line.trim());
        if ln == 1 && t == "---" {
            in_fm = true;
            continue;
        }
        if in_fm {
            if t == "---" {
                (in_fm, in_hero) = (false, false);
                continue;
            }
            let dyn_hit = if !line.starts_with([' ', '\t']) {
                in_hero = t.split_once(':').is_some_and(|(k, _)| k.trim() == "hero");
                in_hero && t.split_once(':').is_some_and(|(_, v)| has_dyn_hero_key(v))
            } else {
                in_hero && has_dyn_hero_key(t)
            };
            if dyn_hit {
                push(
                    out,
                    "md-components/hero-dynamic",
                    "warning",
                    ln,
                    "hero key requires Jekyll fallback",
                );
            }
            continue;
        }
        let ts = line.trim_start();
        if let Some((ch, min_len, _)) = fence {
            let n = ts.chars().take_while(|&c| c == ch).count();
            if n >= min_len && ts[n..].trim().is_empty() {
                fence = None;
            }
            continue;
        }
        let fc = ts.chars().next().unwrap_or('\0');
        let n = ts.chars().take_while(|&c| c == fc).count();
        if matches!(fc, '`' | '~') && n >= 3 {
            fence = Some((fc, n, ln));
            continue;
        }
        let clean = strip_inline_code(line);
        if has_unsafe_md_link(&clean) {
            push(
                out,
                "md-components/unsafe-url",
                "error",
                ln,
                "unsafe URL scheme in markdown link",
            );
        }
        if in_raw {
            if has_raw_close(&clean) {
                in_raw = false;
            }
            continue;
        }
        if let Some(after) = raw_open_pos(&clean) {
            if !has_raw_close(&clean[after..]) {
                in_raw = true;
            }
            continue;
        }
        if clean.contains("{%") || clean.contains("{{") {
            push(
                out,
                "md-components/liquid-fallback",
                "note",
                ln,
                "Liquid tag triggers Jekyll fallback",
            );
        }
    }
    if let Some((_, _, s)) = fence {
        push(
            out,
            "md-components/unclosed-fence",
            "error",
            s,
            "unclosed fenced code block",
        );
    }
}
