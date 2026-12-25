use std::fs;
use std::io::Read;

use jekyll_modootoday_audit::{audit_site_with_config, AuditConfig};
use jekyll_modootoday_core::{BuildConfig, Envelope, ABI_VERSION, ENGINE_VERSION};
use jekyll_modootoday_markdown::render_batch_json;
use jekyll_modootoday_render::{build_site, precompute_site_index};
use jekyll_modootoday_transform::transform_html_json;

pub fn run(args: &[String]) -> Result<String, (u8, String)> {
    let Some(cmd) = args.first().map(String::as_str) else {
        return Err((2, usage()));
    };
    match cmd {
        "--version" | "-V" => Ok(ENGINE_VERSION.to_owned()),
        "--abi-version" => Ok(ABI_VERSION.to_string()),
        "--help" | "-h" => Ok(usage()),
        "batch" => cmd_batch(),
        "precompute" => cmd_precompute(&args[1..]),
        "audit" => cmd_audit(&args[1..]),
        "build" => cmd_build(&args[1..]),
        "transform" => cmd_transform(),
        other => Err((2, format!("unknown command: {other}\n{}", usage()))),
    }
}

fn usage() -> String {
    "usage: jekyll-modootoday <build|batch|precompute|audit|transform|--version|--abi-version>"
        .to_owned()
}

fn read_stdin() -> Result<String, (u8, String)> {
    let mut buf = String::new();
    std::io::stdin()
        .read_to_string(&mut buf)
        .map_err(|e| (1, e.to_string()))?;
    Ok(buf)
}

fn cmd_batch() -> Result<String, (u8, String)> {
    let input = read_stdin()?;
    let res = render_batch_json(&input).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    serde_json::to_string(&Envelope::ok(res)).map_err(|e| (1, e.to_string()))
}

fn cmd_precompute(args: &[String]) -> Result<String, (u8, String)> {
    let mut site = ".".to_owned();
    let mut out_path: Option<String> = None;
    let mut i = 0;
    while i < args.len() {
        if let Some(v) = args[i].strip_prefix("--out=") {
            out_path = Some(v.to_owned());
        } else if args[i] == "--out" && i + 1 < args.len() {
            i += 1;
            out_path = Some(args[i].clone());
        } else {
            site = args[i].clone();
        }
        i += 1;
    }
    let idx = precompute_site_index(&site).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    if let Some(dest) = out_path {
        let bytes = serde_json::to_vec(&idx).map_err(|e| (1, e.to_string()))?;
        fs::write(&dest, bytes).map_err(|e| (1, e.to_string()))?;
    }
    serde_json::to_string(&Envelope::ok(idx)).map_err(|e| (1, e.to_string()))
}

fn cmd_audit(args: &[String]) -> Result<String, (u8, String)> {
    let mut cfg = AuditConfig {
        site_dir: "_site".to_owned(),
        baseurl: String::new(),
    };
    let mut i = 0;
    while i < args.len() {
        if let Some(v) = args[i].strip_prefix("--baseurl=") {
            cfg.baseurl = v.to_owned();
        } else if args[i] == "--baseurl" && i + 1 < args.len() {
            i += 1;
            cfg.baseurl = args[i].clone();
        } else {
            cfg.site_dir = args[i].clone();
        }
        i += 1;
    }
    let report =
        audit_site_with_config(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    let json = serde_json::to_string(&Envelope::ok(&report)).map_err(|e| (1, e.to_string()))?;
    if report.errors > 0 {
        Err((1, json))
    } else {
        Ok(json)
    }
}

fn cmd_transform() -> Result<String, (u8, String)> {
    let input = read_stdin()?;
    let res = transform_html_json(&input).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    serde_json::to_string(&Envelope::ok(res)).map_err(|e| (1, e.to_string()))
}

fn cmd_build(args: &[String]) -> Result<String, (u8, String)> {
    let flat_urls = args.iter().any(|a| a == "--flat-urls");
    let pos: Vec<&String> = args.iter().filter(|a| *a != "--flat-urls").collect();
    let cfg_json = if pos.first().map(|s| s.as_str()) == Some("--config") && pos.len() > 1 {
        fs::read_to_string(pos[1]).map_err(|e| (1, e.to_string()))?
    } else if let Some(p) = pos.first().and_then(|s| s.strip_prefix("--config=")) {
        fs::read_to_string(p).map_err(|e| (1, e.to_string()))?
    } else if pos.len() >= 2 {
        serde_json::to_string(&BuildConfig {
            source: pos[0].clone(),
            destination: pos[1].clone(),
            site_url: "https://example.com".to_owned(),
            title: "Documentation".to_owned(),
            lang: "en".to_owned(),
            chunk_size: 2048,
            diff_cache: true,
            emit_twins: true,
            cache_dir: None,
            llms_full_max_pages: 2000,
            flat_urls,
        })
        .map_err(|e| (1, e.to_string()))?
    } else {
        read_stdin()?
    };
    let mut cfg: BuildConfig = serde_json::from_str(&cfg_json)
        .map_err(|e| (2, err_json("invalid_input", &e.to_string())))?;
    cfg.flat_urls |= flat_urls;
    let report = build_site(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    serde_json::to_string(&Envelope::ok(report)).map_err(|e| (1, e.to_string()))
}

fn err_json(code: &str, msg: &str) -> String {
    serde_json::to_string(&Envelope::<serde_json::Value>::err(code, msg))
        .unwrap_or_else(|_| msg.to_owned())
}
