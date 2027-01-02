use std::fs;
use std::io::{BufRead, Write};
use std::net::TcpStream;

use jekyll_modootoday_core::{EngineError, SafeRoot};

use super::encoding::pick_sidecar;
use super::util::{inject_reload_script, mime_type};

const CSP: &str = "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; object-src 'none'; base-uri 'self'";
const MAX_SERVE_BYTES: u64 = 16 * 1024 * 1024;

pub(crate) fn read_req_headers(reader: &mut impl BufRead) -> (String, String, Option<String>) {
    let (mut enc, mut host, mut origin) = (String::new(), None::<String>, None::<String>);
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
            let kn = k.trim();
            if kn.eq_ignore_ascii_case("accept-encoding") {
                if !enc.is_empty() {
                    enc.push(',');
                }
                enc.push_str(v.trim());
            } else if kn.eq_ignore_ascii_case("host") {
                host = Some(match host {
                    None => v.trim().to_owned(),
                    Some(_) => "\x01DUP".to_owned(),
                });
            } else if kn.eq_ignore_ascii_case("origin") {
                origin = Some(match origin {
                    None => v.trim().to_owned(),
                    Some(_) => "\x01DUP".to_owned(),
                });
            }
        }
    }
    (enc, host.unwrap_or_default(), origin)
}

pub(crate) fn send_file(
    stream: &mut TcpStream,
    status: &str,
    method: &str,
    path: &std::path::Path,
    inject: bool,
    accept_encoding: &str,
) {
    let ct = mime_type(&path.to_string_lossy());
    let mut vary_enc = false;
    if !(inject && ct.starts_with("text/html")) {
        let (picked, any_sidecar) = pick_sidecar(path, accept_encoding, MAX_SERVE_BYTES);
        vary_enc = any_sidecar;
        if let Some((sidecar, enc)) = picked {
            if let Ok(body) = fs::read(&sidecar) {
                return send_resp_enc(stream, status, ct, method, &body, Some(enc), true);
            }
        }
    }
    let Ok(meta) = fs::metadata(path) else {
        return send_resp(
            stream,
            "404 Not Found",
            "text/plain; charset=utf-8",
            method,
            b"not found",
        );
    };
    if meta.len() > MAX_SERVE_BYTES {
        return send_resp(
            stream,
            "413 Payload Too Large",
            "text/plain; charset=utf-8",
            method,
            b"file too large",
        );
    }
    let Ok(body) = fs::read(path) else {
        return send_resp(
            stream,
            "404 Not Found",
            "text/plain; charset=utf-8",
            method,
            b"not found",
        );
    };
    let body = if inject && ct.starts_with("text/html") {
        inject_reload_script(body)
    } else {
        body
    };
    send_resp_enc(stream, status, ct, method, &body, None, vary_enc);
}

pub(crate) fn send_resp(stream: &mut TcpStream, status: &str, ct: &str, method: &str, body: &[u8]) {
    send_resp_enc(stream, status, ct, method, body, None, false);
}

fn send_resp_enc(
    stream: &mut TcpStream,
    status: &str,
    ct: &str,
    method: &str,
    body: &[u8],
    encoding: Option<&str>,
    vary_enc: bool,
) {
    let enc_hdr = encoding
        .map(|e| format!("Content-Encoding: {e}\r\n"))
        .unwrap_or_default();
    let vary_hdr = if vary_enc {
        "Vary: Accept-Encoding\r\n"
    } else {
        ""
    };
    let hdr = format!(
        "HTTP/1.1 {status}\r\nContent-Type: {ct}\r\n{enc_hdr}{vary_hdr}Content-Length: {}\r\n\
         X-Content-Type-Options: nosniff\r\nContent-Security-Policy: {CSP}\r\n\
         Cache-Control: no-store\r\nConnection: close\r\n\r\n",
        body.len()
    );
    let _ = stream.write_all(hdr.as_bytes());
    if method != "HEAD" {
        let _ = stream.write_all(body);
    }
}

pub(crate) fn fallback_html(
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
