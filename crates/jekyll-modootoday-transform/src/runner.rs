use std::collections::BTreeMap;

use jekyll_modootoday_core::Result;
use serde::{Deserialize, Serialize};

use crate::alerts::transform_alerts;
use crate::badges::transform_badges;
use crate::code_annotations::transform_code_dx;
use crate::figures::transform_figures;
use crate::image_dims::transform_image_dims;
use crate::kbd::transform_kbd;

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct TransformRequest {
    pub html: String,
    #[serde(default = "default_true")]
    pub badges: bool,
    #[serde(default = "default_true")]
    pub kbd: bool,
    #[serde(default = "default_true")]
    pub figure: bool,
    #[serde(default)]
    pub code_annotations: bool,
    #[serde(default)]
    pub code_line_numbers: bool,
    #[serde(default)]
    pub paper_print: bool,
    #[serde(default)]
    pub labels: BTreeMap<String, String>,
    #[serde(default)]
    pub icons: BTreeMap<String, String>,
    #[serde(default)]
    pub image_dims: BTreeMap<String, [u32; 2]>,
    #[serde(default)]
    pub baseurl: String,
    #[serde(default)]
    pub page_url: String,
}

fn default_true() -> bool {
    true
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct TransformResult {
    pub html: String,
    pub changed: bool,
}

/// Applies enabled `md-components v1` HTML transforms in canonical order.
pub fn transform_html(req: &TransformRequest) -> TransformResult {
    let mut out = transform_alerts(&req.html, &req.labels, &req.icons);
    if req.badges {
        out = transform_badges(&out, &req.labels);
    }
    if req.kbd {
        out = transform_kbd(&out);
    }
    if !req.image_dims.is_empty() {
        out = transform_image_dims(&out, &req.image_dims, &req.baseurl, &req.page_url);
    }
    if req.figure {
        out = transform_figures(&out, req.paper_print, &req.labels);
    }
    if req.code_annotations || req.code_line_numbers {
        out = transform_code_dx(&out, req.code_annotations, req.code_line_numbers);
    }
    let changed = out != req.html;
    TransformResult { html: out, changed }
}

/// Parses a `TransformRequest` JSON payload and returns `TransformResult`.
pub fn transform_html_json(input_json: &str) -> Result<TransformResult> {
    let req: TransformRequest = serde_json::from_str(input_json)?;
    Ok(transform_html(&req))
}
