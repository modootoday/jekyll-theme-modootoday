mod encoding;
mod resp;
pub(crate) mod studio;
pub(crate) mod studio_diag;
mod studio_lint;
mod studio_lint_rules;
mod studio_sse;
mod util;

use std::io::{BufRead, BufReader, Read};
use std::net::TcpStream;
use std::sync::atomic::AtomicU64;
use std::time::Duration;

use jekyll_modootoday_core::{EngineError, SafeRoot};

use self::resp::{fallback_html, read_req_headers, send_file, send_resp};
use self::studio::handle_studio;
use self::studio_diag::StudioState;
use self::util::{percent_decode, resolve_rel, serve_sse, strip_baseurl, RELOAD_JS};

pub(crate) fn handle_connection(
    mut stream: TcpStream,
    root: &SafeRoot,
    baseurl: &str,
    gen: &AtomicU64,
    studio: Option<&StudioState>,
) {
    let _ = stream.set_read_timeout(Some(Duration::from_secs(5)));
    let Ok(rs) = stream.try_clone() else { return };
    let mut line = String::new();
    let mut reader = BufReader::new(rs.take(8192));
    if reader.read_line(&mut line).unwrap_or(0) == 0 {
        return;
    }
    let (accept_enc, host_hdr, origin_hdr) = read_req_headers(&mut reader);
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
    if stripped == "/__mt_studio" || stripped.starts_with("/__mt_studio/") {
        return match studio {
            Some(state) => handle_studio(
                &mut stream,
                method,
                stripped,
                &host_hdr,
                origin_hdr.as_deref(),
                state,
            ),
            None => send_resp(
                &mut stream,
                "404 Not Found",
                "text/plain; charset=utf-8",
                method,
                b"not found",
            ),
        };
    }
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
