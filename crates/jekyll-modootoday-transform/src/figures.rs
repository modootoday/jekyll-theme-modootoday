use std::collections::BTreeMap;

use jekyll_modootoday_core::escape_html;

const MARKER: &str = "<p><img ";

/// Converts standalone `<p><img ...></p>` followed by `<p><em>caption</em></p>`
/// into `<figure class="mt-figure">` (or `.mt-figure-svg.mt-figure-fluid` for `.svg`).
pub fn transform_figures(
    html: &str,
    paper_print: bool,
    labels: &BTreeMap<String, String>,
) -> String {
    if !html.contains(MARKER) {
        return html.to_owned();
    }
    let diagram_label = labels
        .get("diagram_label")
        .map(String::as_str)
        .unwrap_or("Diagram");
    let fig_label_attr = if paper_print {
        let fl = labels
            .get("print_figure")
            .map(String::as_str)
            .unwrap_or("Figure");
        format!(" data-fig-label=\"{}\"", escape_html(fl))
    } else {
        String::new()
    };

    let mut parts = html.split(MARKER);
    let mut out = String::with_capacity(html.len() + 64);
    if let Some(first) = parts.next() {
        out.push_str(first);
    }
    for b in parts {
        let Some(p_end) = b.find("</p>") else {
            out.push_str(MARKER);
            out.push_str(b);
            continue;
        };
        let img = &b[..p_end];
        let after = &b[p_end + 4..];
        let single_tag = img.matches('>').count() == 1;
        let a2 = after.trim_start();
        let cap_opt = if single_tag && a2.starts_with("<p><em>") {
            let inner = &a2[7..];
            inner.find("</em></p>").and_then(|end| {
                let cap = &inner[..end];
                if cap.contains("<p") || cap.contains("</em>") || cap.is_empty() {
                    None
                } else {
                    Some((cap, &inner[end + 9..]))
                }
            })
        } else {
            None
        };
        let Some((cap, rest)) = cap_opt else {
            out.push_str(MARKER);
            out.push_str(b);
            continue;
        };
        if is_svg_img(img) {
            let plain_cap = strip_tags(cap).trim().to_owned();
            let aria = if plain_cap.is_empty() {
                escape_html(diagram_label)
            } else if let Some(tmpl) = labels.get("region_named") {
                escape_html(
                    &tmpl
                        .replace("[label]", diagram_label)
                        .replace("[name]", &plain_cap),
                )
            } else {
                escape_html(&format!("{diagram_label}, {plain_cap}"))
            };
            out.push_str(&format!(
                "<figure class=\"mt-figure mt-figure-svg mt-figure-fluid\">\
                 <div class=\"mt-figure-scroll\" tabindex=\"0\" role=\"region\" aria-label=\"{aria}\">\
                 <img {img}</div><figcaption{fig_label_attr}>{cap}</figcaption></figure>{rest}"
            ));
        } else {
            out.push_str(&format!(
                "<figure class=\"mt-figure\"><img {img}<figcaption{fig_label_attr}>{cap}</figcaption></figure>{rest}"
            ));
        }
    }
    out
}

fn is_svg_img(img: &str) -> bool {
    let Some(pos) = img.find("src=\"") else {
        return false;
    };
    let after = &img[pos + 5..];
    let src = after.split('"').next().unwrap_or("");
    let clean = src
        .split('?')
        .next()
        .unwrap_or(src)
        .split('#')
        .next()
        .unwrap_or(src);
    clean.to_ascii_lowercase().ends_with(".svg")
}

fn strip_tags(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    let mut in_tag = false;
    for ch in s.chars() {
        match ch {
            '<' => in_tag = true,
            '>' => in_tag = false,
            _ if !in_tag => out.push(ch),
            _ => {}
        }
    }
    out
}
