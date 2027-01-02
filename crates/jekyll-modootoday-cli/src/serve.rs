use std::io::Write;
use std::net::TcpListener;
use std::path::Path;
use std::sync::atomic::{AtomicU64, AtomicUsize, Ordering};
use std::sync::Arc;

use jekyll_modootoday_core::{Envelope, SafeRoot};
use jekyll_modootoday_render::build_site;
use jekyll_modootoday_render::shell::norm_baseurl;

use crate::args::{err_json, strip_bool, take_opt};
use crate::config_read::read_site_defaults;
use crate::flags::{make_build_cfg, take_build_flags};
use crate::http::handle_connection;
use crate::http::studio_diag::{collect_studio_snapshot, StudioState};
use crate::serve_watch::spawn_watcher;

const MAX_CONNS: usize = 64;
struct ConnGuard(Arc<AtomicUsize>);
impl Drop for ConnGuard {
    fn drop(&mut self) {
        self.0.fetch_sub(1, Ordering::Release);
    }
}

/// Runs `jekyll-modootoday serve`: loopback-only HTTP server with SSE reload and optional `--studio`.
pub fn cmd_serve(args: &[String]) -> Result<String, (u8, String)> {
    let (flags, args) = take_build_flags(args)?;
    let (once, args) = strip_bool(&args, "--once");
    let (studio_on, args) = strip_bool(&args, "--studio");
    let (src_opt, args) = take_opt(&args, "--source")?;
    let (dst_opt, args) = take_opt(&args, "--dest")?;
    let (host_opt, args) = take_opt(&args, "--host")?;
    let (port_opt, args) = take_opt(&args, "--port")?;
    let (int_opt, pos) = take_opt(&args, "--interval-ms")?;

    let host = host_opt.unwrap_or_else(|| "127.0.0.1".to_owned());
    let bind_ip = match host.as_str() {
        "127.0.0.1" | "localhost" => "127.0.0.1",
        "::1" | "[::1]" => "[::1]",
        _ => {
            return Err((
                2,
                err_json("invalid_input", "serve only allows loopback hosts"),
            ));
        }
    };
    let port: u16 = match port_opt {
        Some(s) => s
            .parse()
            .map_err(|_| (2, err_json("invalid_input", "invalid --port")))?,
        None => 4000,
    };
    let interval_ms = match int_opt {
        Some(s) => s
            .parse::<u64>()
            .map_err(|_| (2, err_json("invalid_input", "invalid --interval-ms")))?
            .max(50),
        None => 500,
    };
    let source = src_opt
        .or_else(|| pos.first().cloned())
        .ok_or_else(|| (2, err_json("invalid_input", "serve requires --source=DIR")))?;
    let destination = dst_opt
        .or_else(|| pos.get(1).cloned())
        .ok_or_else(|| (2, err_json("invalid_input", "serve requires --dest=DIR")))?;

    let defs = read_site_defaults(Path::new(&source));
    let mut cfg = make_build_cfg(
        source.clone(),
        destination.clone(),
        "https://example.com".into(),
        &flags,
        defs,
    );
    let baseurl = norm_baseurl(&cfg.baseurl);
    cfg.baseurl = baseurl.clone();
    let report = build_site(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    let listener = TcpListener::bind(format!("{bind_ip}:{port}"))
        .map_err(|e| (1, err_json("io_error", &e.to_string())))?;
    let local_port = listener.local_addr().map(|a| a.port()).unwrap_or(port);
    let url = format!("http://{bind_ip}:{local_port}{baseurl}/");
    let mut info = serde_json::json!({ "url": url, "report": report });
    if studio_on {
        let su = format!("http://{bind_ip}:{local_port}{baseurl}/__mt_studio/");
        info["studio_url"] = serde_json::Value::String(su);
    }
    let json = serde_json::to_string(&Envelope::ok(info)).map_err(|e| (1, e.to_string()))?;
    if once {
        return Ok(json);
    }
    let _ = writeln!(std::io::stdout(), "{json}");
    let _ = std::io::stdout().flush();

    let gen = Arc::new(AtomicU64::new(1 << 1));
    let studio_state = studio_on.then(|| {
        let initial = collect_studio_snapshot(
            Path::new(&source),
            Path::new(&destination),
            &baseurl,
            1,
            None,
        );
        Arc::new(StudioState::new(initial))
    });
    spawn_watcher(
        cfg,
        baseurl.clone(),
        interval_ms,
        Arc::clone(&gen),
        studio_state.clone(),
    );

    let root = SafeRoot::open(&destination).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    let active = Arc::new(AtomicUsize::new(0));
    for conn in listener.incoming().flatten() {
        if active.fetch_add(1, Ordering::AcqRel) >= MAX_CONNS {
            active.fetch_sub(1, Ordering::Release);
            continue;
        }
        let (guard, root_c, base_c, gen_c, st_c) = (
            ConnGuard(Arc::clone(&active)),
            root.clone(),
            baseurl.clone(),
            Arc::clone(&gen),
            studio_state.clone(),
        );
        std::thread::spawn(move || {
            let _g = guard;
            handle_connection(conn, &root_c, &base_c, &gen_c, st_c.as_deref());
        });
    }
    Ok(json)
}
