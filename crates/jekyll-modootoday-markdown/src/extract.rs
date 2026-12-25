/// Normalizes outbound link destinations discovered during 1-pass Markdown rendering.
/// Skips empty links, fragments, mailto/tel/data/javascript schemes.
pub fn normalize_outbound_link(dest: &str) -> Option<String> {
    let trimmed = dest.trim();
    if trimmed.is_empty() || trimmed.starts_with('#') {
        return None;
    }
    let lower = trimmed.to_ascii_lowercase();
    if lower.starts_with("javascript:")
        || lower.starts_with("data:")
        || lower.starts_with("mailto:")
        || lower.starts_with("tel:")
    {
        return None;
    }
    Some(trimmed.to_owned())
}

/// Strips query/fragment parts from an internal URL path when building backlink keys.
pub fn internal_link_path(dest: &str) -> Option<String> {
    let norm = normalize_outbound_link(dest)?;
    if norm.contains("://") || norm.starts_with("//") {
        return None;
    }
    let no_frag = norm.split('#').next().unwrap_or(&norm);
    let no_query = no_frag.split('?').next().unwrap_or(no_frag);
    if no_query.is_empty() {
        return None;
    }
    if no_query.starts_with('/') {
        Some(no_query.to_owned())
    } else {
        Some(format!("/{no_query}"))
    }
}
