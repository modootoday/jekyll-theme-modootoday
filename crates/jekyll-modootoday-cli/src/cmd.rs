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

fn parse_flag<'a>(args: &'a [String], name: &str) -> (Option<String>, Vec<&'a String>) {
    let prefix = format!("{name}=");
    let (mut val, mut rest, mut i) = (None, Vec::new(), 0);
    while i < args.len() {
        if let Some(v) = args[i].strip_prefix(&prefix) {
            val = Some(v.to_owned());
        } else if args[i] == name && i + 1 < args.len() {
            i += 1;
            val = Some(args[i].clone());
        } else {
            rest.push(&args[i]);
        }
        i += 1;
    }
    (val, rest)
}

fn cmd_precompute(args: &[String]) -> Result<String, (u8, String)> {
    let (out_path, pos) = parse_flag(args, "--out");
    let site = pos.first().map(|s| s.as_str()).unwrap_or(".");
    let idx = precompute_site_index(site).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    if let Some(dest) = out_path {
        let bytes = serde_json::to_vec(&idx).map_err(|e| (1, e.to_string()))?;
        fs::write(&dest, bytes).map_err(|e| (1, e.to_string()))?;
    }
    serde_json::to_string(&Envelope::ok(idx)).map_err(|e| (1, e.to_string()))
}

fn cmd_audit(args: &[String]) -> Result<String, (u8, String)> {
    let (baseurl, pos) = parse_flag(args, "--baseurl");
    let cfg = AuditConfig {
        site_dir: pos
            .first()
            .map(|s| s.as_str())
            .unwrap_or("_site")
            .to_owned(),
        baseurl: baseurl.unwrap_or_default(),
    };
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
    let no_flat: Vec<String> = args
        .iter()
        .filter(|a| *a != "--flat-urls")
        .cloned()
        .collect();
    let (baseurl_opt, rest) = parse_flag(&no_flat, "--baseurl");
    let no_base: Vec<String> = rest.into_iter().cloned().collect();
    let (cfg_path, pos) = parse_flag(&no_base, "--config");
    let cfg_json = if let Some(p) = cfg_path {
        fs::read_to_string(p).map_err(|e| (1, e.to_string()))?
    } else if pos.len() >= 2 {
        serde_json::to_string(&BuildConfig {
            source: pos[0].clone(),
            destination: pos[1].clone(),
            site_url: "https://example.com".to_owned(),
            baseurl: baseurl_opt.clone().unwrap_or_default(),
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
    if let Some(b) = baseurl_opt {
        cfg.baseurl = b;
    }
    let report = build_site(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    serde_json::to_string(&Envelope::ok(report)).map_err(|e| (1, e.to_string()))
}

fn err_json(code: &str, msg: &str) -> String {
    serde_json::to_string(&Envelope::<serde_json::Value>::err(code, msg))
        .unwrap_or_else(|_| msg.to_owned())
}
