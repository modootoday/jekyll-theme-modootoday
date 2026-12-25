use pulldown_cmark::{html, Event};

pub(crate) fn flush_events(
    active_fn: &mut Option<(String, String)>,
    evs: &mut Vec<Event<'_>>,
    out: &mut String,
) {
    if evs.is_empty() {
        return;
    }
    let dst = match active_fn {
        Some((_, ref mut b)) => b,
        None => out,
    };
    html::push_html(dst, evs.drain(..));
}

pub(crate) fn push_out(
    active_fn: &mut Option<(String, String)>,
    evs: &mut Vec<Event<'_>>,
    out: &mut String,
    s: String,
) {
    flush_events(active_fn, evs, out);
    match active_fn {
        Some((_, ref mut b)) => b.push_str(&s),
        None => out.push_str(&s),
    }
}

pub(crate) fn render_heading_html(lvl: u8, slug: &str, evs: &mut Vec<Event<'_>>) -> String {
    let mut inner = String::new();
    html::push_html(&mut inner, evs.drain(..));
    format!(
        "<h{lvl} id=\"{}\">{inner}</h{lvl}>\n",
        jekyll_modootoday_core::escape_html(slug)
    )
}
