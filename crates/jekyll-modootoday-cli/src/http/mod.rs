mod encoding;
mod resp;
mod util;

use std::io::{BufRead, BufReader, Read};
use std::net::TcpStream;
use std::sync::atomic::AtomicU64;
use std::time::Duration;

use jekyll_modootoday_core::{EngineError, SafeRoot};

use self::resp::{fallback_html, send_file, send_resp};
use self::util::{percent_decode, resolve_rel, serve_sse, strip_baseurl, RELOAD_JS};

pub(crate) fn handle_connection(
    mut stream: TcpStream,
    root: &SafeRoot,
    baseurl: &str,
    gen: &AtomicU64,
) {
    let _ = stream.set_read_timeout(Some(Duration::from_secs(5)));
    let Ok(rs) = stream.try_clone() else { return };
    let mut line = String::new();
    let mut reader = BufReader::new(rs.take(8192));
    if reader.read_line(&mut line).unwrap_or(0) == 0 {
        return;
    }
    let mut accept_enc = String::new();
    for _ in 0..64 {
        let mut hline = String::new();
        if reader.read_line(&mut hline).unwrap_or(0) == 0 {
            break;
        }
        let h = hline.trim_end_matches(['\r', '\n']);
        if h.is_empty() {
            break;
        }
        if let Some((k, v)) = h.split_once(':') {
            if k.trim().eq_ignore_ascii_case("accept-encoding") {
                if !accept_enc.is_empty() {
                    accept_enc.push(',');
                }
                accept_enc.push_str(v.trim());
            }
        }
    }
    let mut parts = line.split_whitespace();
    let method = parts.next().unwrap_or("");
    let raw_target = parts.next().unwrap_or("/");
    if method != "GET" && method != "HEAD" {
        return send_resp(
            &mut stream,
            "405 Method Not Allowed",
            "text/plain; charset=utf-8",
            method,
            b"method not allowed",
        );
    }
    let path_only = raw_target
        .split('#')
        .next()
        .unwrap_or(raw_target)
        .split('?')
        .next()
        .unwrap_or(raw_target);
    let stripped = strip_baseurl(path_only, baseurl);
    if stripped == "/__mt_reload" {
        return serve_sse(stream, gen);
    }
    if stripped == "/__mt_reload.js" {
        return send_resp(
            &mut stream,
            "200 OK",
            "application/javascript; charset=utf-8",
            method,
            RELOAD_JS.as_bytes(),
        );
    }
    let Some(decoded) = percent_decode(stripped) else {
        return send_resp(
            &mut stream,
            "400 Bad Request",
            "text/plain; charset=utf-8",
            method,
            b"invalid path encoding",
        );
    };
    let lower = stripped.to_ascii_lowercase();
    if lower.contains("%2e")
        || lower.contains("%5c")
        || decoded.contains("..")
        || decoded.contains(['\\', '\0'])
    {
        return send_resp(
            &mut stream,
            "403 Forbidden",
            "text/plain; charset=utf-8",
            method,
            b"forbidden",
        );
    }
    let rel = resolve_rel(&decoded);
    match root
        .resolve_existing(&rel)
        .or_else(|e| fallback_html(root, &rel, e))
    {
        Ok(path) => send_file(&mut stream, "200 OK", method, &path, true, &accept_enc),
        Err(EngineError::UnsafePath(_) | EngineError::SymlinkRejected(_)) => send_resp(
            &mut stream,
            "403 Forbidden",
            "text/plain; charset=utf-8",
            method,
            b"forbidden",
        ),
        Err(_) => match root.resolve_existing("404.html") {
            Ok(p) => send_file(&mut stream, "404 Not Found", method, &p, false, &accept_enc),
            Err(_) => send_resp(
                &mut stream,
                "404 Not Found",
                "text/plain; charset=utf-8",
                method,
                b"not found",
            ),
        },
    }
}
