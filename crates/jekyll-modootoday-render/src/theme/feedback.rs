use jekyll_modootoday_core::{escape_html, BuildConfig};

pub use super::actions::render_open_in;
use crate::standalone::sections::valid_https_endpoint;

const FEEDBACK_PROMPT: &str = "Was this page helpful?";

/// Percent-encodes a UTF-8 string using RFC 3986 unreserved characters.
pub(crate) fn url_encode(s: &str) -> String {
    const HEX: &[u8; 16] = b"0123456789ABCDEF";
    let mut out = String::with_capacity(s.len());
    for b in s.bytes() {
        if b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_' | b'.' | b'~') {
            out.push(b as char);
        } else {
            out.push('%');
            out.push(HEX[(b >> 4) as usize] as char);
            out.push(HEX[(b & 0x0f) as usize] as char);
        }
    }
    out
}

/// Validates a GitHub `owner/repo` slug, rejecting traversal, whitespace, control, and URI delimiters.
pub(crate) fn valid_github_repo(repo: &str) -> bool {
    let bad = |c: char| c.is_whitespace() || c.is_control() || "@:?#\\".contains(c);
    if repo.is_empty() || repo.chars().any(bad) {
        return false;
    }
    let mut parts = repo.split('/');
    let (Some(o), Some(n), None) = (parts.next(), parts.next(), parts.next()) else {
        return false;
    };
    !o.is_empty() && !n.is_empty() && !matches!(o, "." | "..") && !matches!(n, "." | "..")
}

fn feedback_hrefs(cfg: &BuildConfig, title: &str, page_abs: &str) -> Option<(String, String)> {
    if let Some(repo) = cfg.doc_feedback_repo.as_deref().filter(|s| !s.is_empty()) {
        if !valid_github_repo(repo) {
            return None;
        }
        let qt = url_encode(&format!("Feedback: {title}"));
        let ls: Vec<&str> = cfg
            .doc_feedback_labels
            .iter()
            .map(|s| s.trim())
            .filter(|s| !s.is_empty())
            .collect();
        let lq = if ls.is_empty() {
            String::new()
        } else {
            format!("&labels={}", url_encode(&ls.join(",")))
        };
        let by = url_encode(&format!("Helpful: yes\n\nPage: {page_abs}"));
        let bn = url_encode(&format!("Helpful: no\n\nPage: {page_abs}"));
        let base = format!("https://github.com/{repo}/issues/new?title={qt}");
        return Some((
            format!("{base}&body={by}{lq}"),
            format!("{base}&body={bn}{lq}"),
        ));
    }
    let url = cfg.doc_feedback_url.as_deref().filter(|s| !s.is_empty())?;
    if !valid_https_endpoint(url) {
        return None;
    }
    let (base, frag) = url.find('#').map_or((url, ""), |i| (&url[..i], &url[i..]));
    let sep = if base.contains('?') { '&' } else { '?' };
    let enc = url_encode(page_abs);
    Some((
        format!("{base}{sep}helpful=yes&page={enc}{frag}"),
        format!("{base}{sep}helpful=no&page={enc}{frag}"),
    ))
}

/// Renders the zero-JS `.mt-feedback` aside matching `_includes/modootoday/pages/doc-feedback.html`.
pub fn render_doc_feedback(
    cfg: &BuildConfig,
    page_enabled: bool,
    page_title: &str,
    page_abs_url: &str,
) -> String {
    if !page_enabled {
        return String::new();
    }
    let Some((yes, no)) = feedback_hrefs(cfg, page_title, page_abs_url) else {
        return String::new();
    };
    let (yes_e, no_e) = (escape_html(&yes), escape_html(&no));
    format!(
        "<aside class=\"mt-feedback\" aria-label=\"{FEEDBACK_PROMPT}\">\
         <span class=\"mt-feedback-prompt\" data-nosnippet>{FEEDBACK_PROMPT}</span>\
         <span class=\"mt-feedback-actions\" data-nosnippet>\
         <a href=\"{yes_e}\" rel=\"noopener noreferrer\" target=\"_blank\">Yes</a>\
         <a href=\"{no_e}\" rel=\"noopener noreferrer\" target=\"_blank\">No</a>\
         </span></aside>"
    )
}
