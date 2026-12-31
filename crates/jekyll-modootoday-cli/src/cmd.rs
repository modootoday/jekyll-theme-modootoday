use std::fs;
use std::io::Read;

use jekyll_modootoday_core::{BuildConfig, Envelope, ABI_VERSION, ENGINE_VERSION};
use jekyll_modootoday_markdown::render_batch_json;
use jekyll_modootoday_render::{build_site, precompute_site_index};
use jekyll_modootoday_transform::transform_html_json;

use crate::args::{atomic_write_file, err_json, take_opt};
use crate::audit_cmd::cmd_audit;
use crate::config_read::read_site_defaults;
use crate::flags::{apply_flags, make_build_cfg, take_build_flags};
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
    let (out_path, pos) = take_opt(args, "--out")?;
    let site = pos.first().map(String::as_str).unwrap_or(".");
    let idx = precompute_site_index(site).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    if let Some(dest) = out_path {
        let bytes = serde_json::to_vec(&idx).map_err(|e| (1, e.to_string()))?;
        atomic_write_file(&dest, &bytes)?;
    }
    serde_json::to_string(&Envelope::ok(idx)).map_err(|e| (1, e.to_string()))
}

fn cmd_transform() -> Result<String, (u8, String)> {
    let input = read_stdin()?;
    let res = transform_html_json(&input).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    serde_json::to_string(&Envelope::ok(res)).map_err(|e| (1, e.to_string()))
}

fn cmd_build(args: &[String]) -> Result<String, (u8, String)> {
    let (flags, rest) = take_build_flags(args)?;
    let (cfg_path, pos) = take_opt(&rest, "--config")?;
    let mut cfg: BuildConfig = if let Some(p) = cfg_path {
        let s = fs::read_to_string(p).map_err(|e| (1, e.to_string()))?;
        serde_json::from_str(&s).map_err(|e| (2, err_json("invalid_input", &e.to_string())))?
    } else if pos.len() >= 2 {
        let defs = read_site_defaults(std::path::Path::new(&pos[0]));
        make_build_cfg(
            pos[0].clone(),
            pos[1].clone(),
            "https://example.com".to_owned(),
            &flags,
            defs,
        )
    } else {
        let s = read_stdin()?;
        serde_json::from_str(&s).map_err(|e| (2, err_json("invalid_input", &e.to_string())))?
    };
    let minify = flags.minify_html;
    apply_flags(&mut cfg, flags);
    let report = build_site(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    if minify {
        jekyll_modootoday_render::minify::minify_site_html(&cfg.destination)
            .map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    }
    serde_json::to_string(&Envelope::ok(report)).map_err(|e| (1, e.to_string()))
}
