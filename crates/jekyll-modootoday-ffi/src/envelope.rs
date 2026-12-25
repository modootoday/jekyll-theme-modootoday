#![forbid(unsafe_code)]

use jekyll_modootoday_audit::audit_site;
use jekyll_modootoday_core::{BuildConfig, EngineError, Envelope};
use jekyll_modootoday_markdown::{render_batch_json, render_with_meta};
use jekyll_modootoday_render::{build_site, precompute_site_index};
use jekyll_modootoday_transform::transform_html_json;
use serde::Serialize;

pub fn encode_ok<T: Serialize>(data: T) -> String {
    serde_json::to_string(&Envelope::ok(data))
        .unwrap_or_else(|e| encode_err("json_error", &e.to_string()))
}

pub fn encode_err(code: &str, message: &str) -> String {
    serde_json::to_string(&Envelope::<serde_json::Value>::err(code, message)).unwrap_or_else(|_| {
        "{\"ok\":false,\"error\":{\"code\":\"internal_error\",\"message\":\"encode failed\"}}"
            .to_owned()
    })
}

pub fn encode_result<T: Serialize>(res: Result<T, EngineError>) -> String {
    match res {
        Ok(val) => encode_ok(val),
        Err(err) => encode_err(err.code(), &err.to_string()),
    }
}

pub fn handle_render_markdown(input: &str) -> String {
    encode_ok(render_with_meta("", input))
}

pub fn handle_render_batch(input_json: &str) -> String {
    encode_result(render_batch_json(input_json))
}

pub fn handle_precompute_index(site_dir: &str) -> String {
    encode_result(precompute_site_index(site_dir))
}

pub fn handle_audit_site(input: &str) -> String {
    // Accepts either a plain site_dir path or JSON {"site_dir": "...", "baseurl": "..."}.
    let trimmed = input.trim();
    let site_dir = if trimmed.starts_with('{') {
        match serde_json::from_str::<serde_json::Value>(trimmed) {
            Ok(v) => match v.get("site_dir").and_then(|s| s.as_str()) {
                Some(dir) => dir.to_owned(),
                None => return encode_err("invalid_input", "missing site_dir"),
            },
            Err(err) => return encode_err("invalid_input", &err.to_string()),
        }
    } else {
        input.to_owned()
    };
    encode_result(audit_site(site_dir))
}

pub fn handle_build_site(config_json: &str) -> String {
    match serde_json::from_str::<BuildConfig>(config_json) {
        Ok(cfg) => encode_result(build_site(&cfg)),
        Err(err) => encode_err("invalid_input", &err.to_string()),
    }
}

pub fn handle_transform_html(input_json: &str) -> String {
    encode_result(transform_html_json(input_json))
}
