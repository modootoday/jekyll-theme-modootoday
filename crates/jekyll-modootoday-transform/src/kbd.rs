use jekyll_modootoday_core::escape_html;

const KBD_OPENS: &[&str] = &[
    "<code class=\"language-plaintext highlighter-rouge\">kbd:",
    "<code>kbd:",
];

/// Converts `kbd:Ctrl+K` code spans into `<kbd class="mt-kbd"><kbd>Ctrl</kbd>+<kbd>K</kbd></kbd>`.
pub fn transform_kbd(html: &str) -> String {
    if !html.contains("kbd:") {
        return html.to_owned();
    }
    let mut out = html.to_owned();
    for &key in KBD_OPENS {
        if out.contains(key) {
            out = replace_kbd(&out, key);
        }
    }
    out
}

fn replace_kbd(html: &str, key: &str) -> String {
    let mut parts = html.split(key);
    let mut out = String::with_capacity(html.len());
    if let Some(first) = parts.next() {
        out.push_str(first);
    }
    for b in parts {
        let Some(end) = b.find("</code>") else {
            out.push_str(key);
            out.push_str(b);
            continue;
        };
        let combo = &b[..end];
        if combo.is_empty() || combo.contains('<') || combo.contains(' ') {
            out.push_str(key);
            out.push_str(b);
            continue;
        }
        let segs: Vec<&str> = combo.split('+').filter(|s| !s.is_empty()).collect();
        if segs.is_empty() {
            out.push_str(key);
            out.push_str(b);
            continue;
        }
        out.push_str("<kbd class=\"mt-kbd\">");
        for (i, k) in segs.into_iter().enumerate() {
            if i > 0 {
                out.push('+');
            }
            out.push_str(&format!("<kbd>{}</kbd>", escape_html(k)));
        }
        out.push_str("</kbd>");
        out.push_str(&b[end + 7..]);
    }
    out
}
