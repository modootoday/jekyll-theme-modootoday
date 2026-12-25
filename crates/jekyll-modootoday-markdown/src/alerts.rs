/// Recognizes GitHub-style alert markers (`[!NOTE]`, `[!TIP]`, `[!IMPORTANT]`,
/// `[!WARNING]`, `[!CAUTION]`) and preserves clean blockquote markup compatible
/// with `_includes/modootoday/markdown/components.html`.
pub fn alert_kind(first_line: &str) -> Option<&'static str> {
    let t = first_line.trim();
    match t {
        "[!NOTE]" => Some("NOTE"),
        "[!TIP]" => Some("TIP"),
        "[!IMPORTANT]" => Some("IMPORTANT"),
        "[!WARNING]" => Some("WARNING"),
        "[!CAUTION]" => Some("CAUTION"),
        _ => None,
    }
}

/// Checks whether a blockquote line starts with a recognized alert marker.
pub fn is_alert_marker(text: &str) -> bool {
    let first = text.lines().next().unwrap_or("");
    alert_kind(first).is_some()
}
