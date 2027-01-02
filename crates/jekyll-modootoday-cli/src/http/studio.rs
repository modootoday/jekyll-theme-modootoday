use std::net::TcpStream;

use super::resp::send_resp;
use super::studio_diag::StudioState;
use super::studio_sse::{serve_studio_sse, STUDIO_HTML, STUDIO_JS};

/// Returns `true` when the HTTP `Host` header refers strictly to loopback.
pub(crate) fn is_loopback_host(host: &str) -> bool {
    let h = host.trim().to_ascii_lowercase();
    if h.is_empty() {
        return false;
    }
    let name = if let Some(rest) = h.strip_prefix('[') {
        let Some((ip, after)) = rest.split_once(']') else {
            return false;
        };
        if !after.is_empty() && !valid_port(after.strip_prefix(':')) {
            return false;
        }
        ip
    } else if h == "::1" {
        "::1"
    } else if let Some((name, port)) = h.rsplit_once(':') {
        if !valid_port(Some(port)) {
            return false;
        }
        name
    } else {
        h.as_str()
    };
    matches!(name, "127.0.0.1" | "localhost" | "::1")
}

/// Returns `true` when an optional `Origin` header is absent or strictly loopback HTTP.
pub(crate) fn is_loopback_origin(origin: Option<&str>) -> bool {
    let Some(raw) = origin.map(str::trim).filter(|s| !s.is_empty()) else {
        return true;
    };
    let lower = raw.to_ascii_lowercase();
    let Some(rest) = lower.strip_prefix("http://") else {
        return false;
    };
    !rest.contains(['/', '?', '#', '@', '\\']) && is_loopback_host(rest)
}

fn valid_port(p: Option<&str>) -> bool {
    p.is_some_and(|s| {
        !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit()) && s.parse::<u16>().is_ok()
    })
}

/// Handles `/__mt_studio/*` requests with strict loopback Host/Origin CSRF defenses.
pub(crate) fn handle_studio(
    stream: &mut TcpStream,
    method: &str,
    path: &str,
    host: &str,
    origin: Option<&str>,
    state: &StudioState,
) {
    if host.contains('\x01')
        || origin.is_some_and(|o| o.contains('\x01'))
        || !is_loopback_host(host)
        || !is_loopback_origin(origin)
    {
        return send_resp(
            stream,
            "403 Forbidden",
            "text/plain; charset=utf-8",
            method,
            b"forbidden",
        );
    }
    match path {
        "/__mt_studio" | "/__mt_studio/" => send_resp(
            stream,
            "200 OK",
            "text/html; charset=utf-8",
            method,
            STUDIO_HTML.as_bytes(),
        ),
        "/__mt_studio/studio.js" => send_resp(
            stream,
            "200 OK",
            "application/javascript; charset=utf-8",
            method,
            STUDIO_JS.as_bytes(),
        ),
        "/__mt_studio/diagnostics.json" => {
            let body = state
                .snap
                .read()
                .ok()
                .map_or_else(|| b"{}".to_vec(), |s| s.to_json_vec());
            send_resp(
                stream,
                "200 OK",
                "application/json; charset=utf-8",
                method,
                &body,
            );
        }
        "/__mt_studio/diagnostics.sarif" => {
            let body = state
                .snap
                .read()
                .ok()
                .map_or_else(|| b"{}".to_vec(), |s| s.sarif.as_bytes().to_vec());
            send_resp(
                stream,
                "200 OK",
                "application/sarif+json; charset=utf-8",
                method,
                &body,
            );
        }
        "/__mt_studio/events" if method == "HEAD" => {
            send_resp(stream, "200 OK", "text/event-stream", method, b"")
        }
        "/__mt_studio/events" => serve_studio_sse(stream, &state.gen, &state.snap),
        _ => send_resp(
            stream,
            "404 Not Found",
            "text/plain; charset=utf-8",
            method,
            b"not found",
        ),
    }
}
