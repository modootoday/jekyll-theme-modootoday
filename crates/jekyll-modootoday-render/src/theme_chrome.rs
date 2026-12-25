use jekyll_modootoday_core::escape_html;

use crate::theme_nav::push_a_esc;
pub use crate::theme_nav::{allowlisted_preset, NavEntry, SiteNav};

const MAX_SIDEBAR: usize = 24;

/// Renders right-hand `<aside class="mt-toc">` from `h2`/`h3` headings when `>= 2` exist.
pub fn render_toc(headings: &[(u8, String, String)]) -> String {
    let items: Vec<_> = headings
        .iter()
        .filter(|(l, id, _)| (*l == 2 || *l == 3) && !id.is_empty())
        .collect();
    if items.len() < 2 {
        return String::new();
    }
    let mut out = String::from(
        "<aside class=\"mt-toc\" aria-label=\"On this page\"><p class=\"mt-toc-title\">On this page</p><ul>",
    );
    for (lvl, id, text) in items {
        out.push_str(if *lvl == 3 {
            "<li class=\"mt-toc-h3\">"
        } else {
            "<li>"
        });
        push_a_esc(&mut out, "", "#", &escape_html(id), &escape_html(text));
        out.push_str("</li>");
    }
    out.push_str("</ul></aside>");
    out
}

/// Renders left `<aside class="mt-sidebar">`, bounded on very large sites (`MAX_SIDEBAR`).
pub fn render_sidebar(nav: &SiteNav, cur_url: &str, base: &str) -> String {
    let total = nav.entries.len();
    if total == 0 {
        return String::new();
    }
    let s = if total <= MAX_SIDEBAR {
        0
    } else {
        nav.pos(cur_url)
            .unwrap_or(0)
            .saturating_sub(MAX_SIDEBAR / 2)
            .min(total - MAX_SIDEBAR)
    };
    let mut out = String::with_capacity(MAX_SIDEBAR * 64 + 64);
    out.push_str("<aside class=\"mt-sidebar\"><nav aria-label=\"Site\"><ul>");
    for e in &nav.entries[s..(s + MAX_SIDEBAR).min(total)] {
        let attr = if e.url == cur_url {
            " aria-current=\"page\""
        } else {
            ""
        };
        out.push_str("<li>");
        push_a_esc(&mut out, attr, base, &e.url_esc, &e.title_esc);
        out.push_str("</li>");
    }
    out.push_str("</ul></nav></aside>");
    out
}

/// Renders `<nav class="mt-breadcrumb">` for nested pages (skipped for root `/`).
pub fn render_breadcrumb(nav: &SiteNav, cur_url: &str, cur_title: &str, base: &str) -> String {
    let parts: Vec<&str> = cur_url
        .trim_matches('/')
        .split('/')
        .filter(|s| !s.is_empty())
        .collect();
    if parts.is_empty() {
        return String::new();
    }
    let mut out = format!(
        "<nav class=\"mt-breadcrumb\" aria-label=\"Breadcrumb\"><ol><li><a href=\"{base}/\">Home</a></li>"
    );
    let mut acc = String::new();
    for seg in &parts[..parts.len() - 1] {
        acc.push('/');
        acc.push_str(seg);
        let dir_url = format!("{acc}/");
        out.push_str("<li>");
        match nav.pos(&dir_url) {
            Some(i) => {
                let e = &nav.entries[i];
                push_a_esc(&mut out, "", base, &e.url_esc, &e.title_esc);
            }
            None => out.push_str(&escape_html(seg)),
        }
        out.push_str("</li>");
    }
    out.push_str(&format!(
        "<li aria-current=\"page\">{}</li></ol></nav>",
        escape_html(cur_title)
    ));
    out
}

/// Renders `<nav class="mt-pagination">` with previous/next page links when neighbors exist.
pub fn render_pagination(nav: &SiteNav, cur_url: &str, base: &str) -> String {
    let Some(pos) = nav.pos(cur_url) else {
        return String::new();
    };
    let prev = pos.checked_sub(1).and_then(|i| nav.entries.get(i));
    let next = nav.entries.get(pos + 1);
    if prev.is_none() && next.is_none() {
        return String::new();
    }
    let mut out = String::from("<nav class=\"mt-pagination\" aria-label=\"Pagination\">");
    if let Some(p) = prev {
        push_a_esc(
            &mut out,
            " class=\"mt-prev\" rel=\"prev\"",
            base,
            &p.url_esc,
            &p.title_esc,
        );
    }
    if let Some(n) = next {
        push_a_esc(
            &mut out,
            " class=\"mt-next\" rel=\"next\"",
            base,
            &n.url_esc,
            &n.title_esc,
        );
    }
    out.push_str("</nav>");
    out
}

/// Renders `<footer class="mt-footer">` with site title and `/llms.txt` link.
pub fn render_footer(brand: &str, base: &str) -> String {
    format!(
        "<footer class=\"mt-footer\"><span>{brand}</span> <a href=\"{base}/llms.txt\">llms.txt</a></footer>"
    )
}
