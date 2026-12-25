use std::io::Write;
use std::net::TcpListener;
use std::path::Path;
use std::sync::atomic::{AtomicU64, AtomicUsize, Ordering};
use std::sync::Arc;
use std::time::Duration;

const MAX_CONNS: usize = 64;

struct ConnGuard(Arc<AtomicUsize>);
impl Drop for ConnGuard {
    fn drop(&mut self) {
        self.0.fetch_sub(1, Ordering::Release);
    }
}

use jekyll_modootoday_core::{BuildConfig, Envelope, SafeRoot};
use jekyll_modootoday_render::build_site;
use jekyll_modootoday_render::shell::norm_baseurl;

use crate::args::{err_json, parse_depth, strip_bool, take_opt};
use crate::config_read::read_site_defaults;
use crate::http::handle_connection;
use crate::watch::snapshot;

/// Runs `jekyll-modootoday serve`: loopback-only HTTP server with snapshot polling and SSE reload.
pub fn cmd_serve(args: &[String]) -> Result<String, (u8, String)> {
    let (flat_urls, args) = strip_bool(args, "--flat-urls");
    let (no_search, args) = strip_bool(&args, "--no-search");
    let (theme_shell, args) = strip_bool(&args, "--theme-shell");
    let (once, args) = strip_bool(&args, "--once");
    let (src_opt, args) = take_opt(&args, "--source");
    let (dst_opt, args) = take_opt(&args, "--dest");
    let (base_opt, args) = take_opt(&args, "--baseurl");
    let (title_opt, args) = take_opt(&args, "--title");
    let (lang_opt, args) = take_opt(&args, "--lang");
    let (preset_opt, args) = take_opt(&args, "--preset");
    let (host_opt, args) = take_opt(&args, "--host");
    let (port_opt, args) = take_opt(&args, "--port");
    let (url_opt, args) = take_opt(&args, "--site-url");
    let (int_opt, args) = take_opt(&args, "--interval-ms");
    let (depth_opt, pos) = take_opt(&args, "--shard-depth");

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
            .parse::<u16>()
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
    let shard_depth = match depth_opt {
        Some(s) => parse_depth(&s)?,
        None => 0,
    };
    let source = src_opt
        .or_else(|| pos.first().cloned())
        .ok_or_else(|| (2, err_json("invalid_input", "serve requires --source=DIR")))?;
    let destination = dst_opt
        .or_else(|| pos.get(1).cloned())
        .ok_or_else(|| (2, err_json("invalid_input", "serve requires --dest=DIR")))?;

    let defs = read_site_defaults(Path::new(&source));
    let baseurl = norm_baseurl(&base_opt.or(defs.baseurl).unwrap_or_default());
    let cfg = BuildConfig {
        source: source.clone(),
        destination: destination.clone(),
        site_url: url_opt.unwrap_or_else(|| "https://example.com".to_owned()),
        baseurl: baseurl.clone(),
        title: title_opt
            .or(defs.title)
            .unwrap_or_else(|| "Documentation".to_owned()),
        lang: lang_opt.or(defs.lang).unwrap_or_else(|| "en".to_owned()),
        chunk_size: 2048,
        diff_cache: true,
        emit_twins: true,
        flat_urls,
        shard_depth,
        emit_search: !no_search,
        theme_shell,
        preset: preset_opt.or(defs.preset).unwrap_or_default(),
        cache_dir: None,
        llms_full_max_pages: 2000,
    };
    let report = build_site(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    let listener = TcpListener::bind(format!("{bind_ip}:{port}"))
        .map_err(|e| (1, err_json("io_error", &e.to_string())))?;
    let local_port = listener.local_addr().map(|a| a.port()).unwrap_or(port);
    let url = format!("http://{bind_ip}:{local_port}{baseurl}/");
    let info = serde_json::json!({ "url": url, "report": report });
    let json = serde_json::to_string(&Envelope::ok(info)).map_err(|e| (1, e.to_string()))?;
    if once {
        return Ok(json);
    }
    let _ = writeln!(std::io::stdout(), "{json}");
    let _ = std::io::stdout().flush();

    let gen = Arc::new(AtomicU64::new(1));
    let poll_gen = Arc::clone(&gen);
    let poll_cfg = cfg;
    std::thread::spawn(move || {
        let mut prev = snapshot(Path::new(&poll_cfg.source));
        loop {
            std::thread::sleep(Duration::from_millis(interval_ms));
            let next = snapshot(Path::new(&poll_cfg.source));
            if next != prev {
                prev = next;
                if build_site(&poll_cfg).is_ok() {
                    poll_gen.fetch_add(1, Ordering::Release);
                }
            }
        }
    });

    let root = SafeRoot::open(&destination).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    let active = Arc::new(AtomicUsize::new(0));
    for conn in listener.incoming().flatten() {
        if active.fetch_add(1, Ordering::AcqRel) >= MAX_CONNS {
            active.fetch_sub(1, Ordering::Release);
            continue;
        }
        let guard = ConnGuard(Arc::clone(&active));
        let root_c = root.clone();
        let base_c = baseurl.clone();
        let gen_c = Arc::clone(&gen);
        std::thread::spawn(move || {
            let _g = guard;
            handle_connection(conn, &root_c, &base_c, &gen_c);
        });
    }
    Ok(json)
}
