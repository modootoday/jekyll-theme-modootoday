#![forbid(unsafe_code)]

//! Thin CLI adapter exposing `build`, `watch`, `serve`, `batch`, `precompute`, `audit`,
//! `transform`, `--version`, and `--abi-version` (adr:modootoday/20261225052002).

mod args;
mod audit_cmd;
mod build_cfg;
mod cmd;
mod config_read;
mod flags;
mod http;
mod http_resp;
mod http_util;
mod serve;
mod watch;

use std::io::Write;
use std::process::ExitCode;

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match cmd::run(&args) {
        Ok(out) => {
            let _ = writeln!(std::io::stdout(), "{out}");
            ExitCode::SUCCESS
        }
        Err((code, msg)) => {
            let _ = writeln!(std::io::stderr(), "{msg}");
            ExitCode::from(code)
        }
    }
}
