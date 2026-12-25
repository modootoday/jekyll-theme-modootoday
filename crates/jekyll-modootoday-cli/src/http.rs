use std::fs;
use std::io::{BufRead, BufReader, Read, Write};
use std::net::TcpStream;
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::Duration;

use jekyll_modootoday_core::{EngineError, SafeRoot};

use crate::http_util::{mime_type, percent_decode, resolve_rel, strip_baseurl};

const CSP: &str = "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; object-src 'none'; base-uri 'self'";
const MAX_SERVE_BYTES: u64 = 16 * 1024 * 1024;

pub(crate) fn handle_connection(
    mut stream: TcpStream,
    root: &SafeRoot,
    baseurl: &str,
    gen: &AtomicU64,
) {
    let _ = stream.set_read_timeout(Some(Duration::from_secs(5)));
    let Ok(reader_stream) = stream.try_clone() else {
        return;
    };
    let mut line = String::new();
    if BufReader::new(reader_stream.take(8192))
        .read_line(&mut line)
        .unwrap_or(0)
        == 0
    {
        return;
    }
    let mut parts = line.split_whitespace();
    let method = parts.next().unwrap_or("");
    let raw_target = parts.next().unwrap_or("/");
    if method != "GET" && method != "HEAD" {
        write_err(&mut stream, "405 Method Not Allowed", "method not allowed");
        return;
    }
    let no_q = raw_target.split('#').next().unwrap_or(raw_target);
    let path_only = no_q.split('?').next().unwrap_or(no_q);
    let stripped = strip_baseurl(path_only, baseurl);
    if stripped == "/__mt_reload" {
        serve_sse(stream, gen);
        return;
    }
    let Some(decoded) = percent_decode(stripped) else {
        write_err(&mut stream, "400 Bad Request", "invalid path encoding");
        return;
    };
    let lower = stripped.to_ascii_lowercase();
    if lower.contains("%2e")
        || lower.contains("%5c")
        || decoded.contains("..")
        || decoded.contains(['\\', '\0'])
    {
        write_err(&mut stream, "403 Forbidden", "forbidden");
        return;
    }
    let rel = resolve_rel(&decoded);
    match root
        .resolve_existing(&rel)
        .or_else(|e| fallback_html(root, &rel, e))
    {
        Ok(path) => send_file(&mut stream, method, &path),
        Err(EngineError::UnsafePath(_) | EngineError::SymlinkRejected(_)) => {
            write_err(&mut stream, "403 Forbidden", "forbidden");
        }
        Err(_) => write_err(&mut stream, "404 Not Found", "not found"),
    }
}

fn send_file(stream: &mut TcpStream, method: &str, path: &std::path::Path) {
    let Ok(meta) = fs::metadata(path) else {
        write_err(stream, "404 Not Found", "not found");
        return;
    };
    if meta.len() > MAX_SERVE_BYTES {
        write_err(stream, "413 Payload Too Large", "file too large");
        return;
    }
    let Ok(body) = fs::read(path) else {
        write_err(stream, "404 Not Found", "not found");
        return;
    };
    let ct = mime_type(&path.to_string_lossy());
    let hdr = format!(
        "HTTP/1.1 200 OK\r\nContent-Type: {ct}\r\nContent-Length: {}\r\n\
         X-Content-Type-Options: nosniff\r\nContent-Security-Policy: {CSP}\r\n\
         Cache-Control: no-store\r\nConnection: close\r\n\r\n",
        body.len()
    );
    let _ = stream.write_all(hdr.as_bytes());
    if method == "GET" {
        let _ = stream.write_all(&body);
    }
}

fn fallback_html(
    root: &SafeRoot,
    rel: &str,
    orig: EngineError,
) -> jekyll_modootoday_core::Result<std::path::PathBuf> {
    if matches!(
        orig,
        EngineError::UnsafePath(_) | EngineError::SymlinkRejected(_)
    ) {
        return Err(orig);
    }
    let stem = rel.strip_suffix("/index.html").unwrap_or(rel);
    if stem != rel {
        return root.resolve_existing(&format!("{stem}.html"));
    }
    Err(orig)
}

fn serve_sse(mut stream: TcpStream, gen: &AtomicU64) {
    let hdr = "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\n\
               Cache-Control: no-cache\r\nConnection: keep-alive\r\n\
               X-Content-Type-Options: nosniff\r\n\r\n: ok\n\n";
    if stream.write_all(hdr.as_bytes()).is_err() || stream.flush().is_err() {
        return;
    }
    let mut seen = gen.load(Ordering::Acquire);
    loop {
        std::thread::sleep(Duration::from_millis(50));
        let cur = gen.load(Ordering::Acquire);
        if cur != seen {
            seen = cur;
            if stream.write_all(b"data: reload\n\n").is_err() || stream.flush().is_err() {
                break;
            }
        }
    }
}

fn write_err(stream: &mut TcpStream, status: &str, msg: &str) {
    let resp = format!(
        "HTTP/1.1 {status}\r\nContent-Type: text/plain; charset=utf-8\r\n\
         Content-Length: {}\r\nX-Content-Type-Options: nosniff\r\n\
         Content-Security-Policy: {CSP}\r\nConnection: close\r\n\r\n{msg}",
        msg.len()
    );
    let _ = stream.write_all(resp.as_bytes());
}
