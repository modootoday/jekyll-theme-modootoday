use jekyll_modootoday_core::escape_html;

/// Preserves display math (`$$...$$`) and inline math (`$...$`) blocks intact
/// so client-side or build-time math renderers can process them unchanged.
pub fn render_display_math(tex: &str) -> String {
    format!("$${}$$", escape_html(tex))
}

pub fn render_inline_math(tex: &str) -> String {
    format!("${}$", escape_html(tex))
}
