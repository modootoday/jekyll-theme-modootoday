use std::fs;
use std::io::Read;

use jekyll_modootoday_audit::{audit_site_with_config, AuditConfig};
use jekyll_modootoday_core::{BuildConfig, Envelope, ABI_VERSION, ENGINE_VERSION};
use jekyll_modootoday_markdown::render_batch_json;
use jekyll_modootoday_render::{build_site, precompute_site_index};
use jekyll_modootoday_transform::transform_html_json;

use crate::args::{apply_meta, err_json, parse_depth, strip_bool, take_meta_flags, take_opt};
use crate::config_read::read_site_defaults;
use crate::serve::cmd_serve;
use crate::watch::cmd_watch;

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
        "watch" => cmd_watch(&args[1..]),
        "serve" => cmd_serve(&args[1..]),
        "transform" => cmd_transform(),
        other => Err((2, format!("unknown command: {other}\n{}", usage()))),
    }
}

fn usage() -> String {
    "usage: jekyll-modootoday <build|watch|serve|batch|precompute|audit|transform|--version|--abi-version>"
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
    let (out_path, pos) = take_opt(args, "--out");
    let site = pos.first().map(String::as_str).unwrap_or(".");
    let idx = precompute_site_index(site).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    if let Some(dest) = out_path {
        let bytes = serde_json::to_vec(&idx).map_err(|e| (1, e.to_string()))?;
        fs::write(&dest, bytes).map_err(|e| (1, e.to_string()))?;
    }
    serde_json::to_string(&Envelope::ok(idx)).map_err(|e| (1, e.to_string()))
}

fn cmd_audit(args: &[String]) -> Result<String, (u8, String)> {
    let (baseurl, pos) = take_opt(args, "--baseurl");
    let cfg = AuditConfig {
        site_dir: pos
            .first()
            .map(String::as_str)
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
    let (flat_urls, rest) = strip_bool(args, "--flat-urls");
    let (no_search, rest) = strip_bool(&rest, "--no-search");
    let (theme_shell, rest) = strip_bool(&rest, "--theme-shell");
    let (meta, rest) = take_meta_flags(&rest);
    let (depth_opt, rest) = take_opt(&rest, "--shard-depth");
    let shard_depth_opt = match depth_opt {
        Some(s) => Some(parse_depth(&s)?),
        None => None,
    };
    let (cfg_path, pos) = take_opt(&rest, "--config");
    let cfg_json = if let Some(p) = cfg_path {
        fs::read_to_string(p).map_err(|e| (1, e.to_string()))?
    } else if pos.len() >= 2 {
        let defs = read_site_defaults(std::path::Path::new(&pos[0]));
        serde_json::to_string(&BuildConfig {
            source: pos[0].clone(),
            destination: pos[1].clone(),
            site_url: "https://example.com".to_owned(),
            baseurl: defs.baseurl.unwrap_or_default(),
            title: defs.title.unwrap_or_else(|| "Documentation".to_owned()),
            lang: defs.lang.unwrap_or_else(|| "en".to_owned()),
            chunk_size: 2048,
            diff_cache: true,
            emit_twins: true,
            flat_urls,
            shard_depth: shard_depth_opt.unwrap_or(0),
            emit_search: !no_search,
            theme_shell,
            preset: defs.preset.unwrap_or_default(),
            cache_dir: None,
            llms_full_max_pages: 2000,
        })
        .map_err(|e| (1, e.to_string()))?
    } else {
        read_stdin()?
    };
    let mut cfg: BuildConfig = serde_json::from_str(&cfg_json)
        .map_err(|e| (2, err_json("invalid_input", &e.to_string())))?;
    cfg.flat_urls |= flat_urls;
    cfg.theme_shell |= theme_shell;
    if no_search {
        cfg.emit_search = false;
    }
    if let Some(d) = shard_depth_opt {
        cfg.shard_depth = d;
    }
    apply_meta(&mut cfg, meta);
    let report = build_site(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    serde_json::to_string(&Envelope::ok(report)).map_err(|e| (1, e.to_string()))
}
