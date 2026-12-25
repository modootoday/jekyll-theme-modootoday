use jekyll_modootoday_core::{MarkdownItem, MarkdownResult, Result};
use rayon::prelude::*;

use crate::render::render_with_meta;

/// Converts a slice of Markdown documents in parallel using `rayon`, preserving input order.
pub fn render_batch(items: &[MarkdownItem]) -> Vec<MarkdownResult> {
    items
        .par_iter()
        .map(|item| render_with_meta(&item.id, &item.source))
        .collect()
}

/// Parses a JSON array of `{id, source}` items and returns rendered results as JSON.
pub fn render_batch_json(input_json: &str) -> Result<Vec<MarkdownResult>> {
    let items: Vec<MarkdownItem> = serde_json::from_str(input_json)?;
    Ok(render_batch(&items))
}
