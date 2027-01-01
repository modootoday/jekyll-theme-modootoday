use std::io::Write;
use std::net::TcpStream;
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::Duration;

pub(crate) const RELOAD_JS: &str = "(function(){var e=new EventSource('/__mt_reload');e.onmessage=function(m){if(m.data==='css'){var t=Date.now(),ls=document.querySelectorAll('link[rel=\"stylesheet\"]');for(var i=0;i<ls.length;i++){var l=ls[i],h=l.getAttribute('href');if(h){var u=h.split('#'),q=u[0].split('?'),ps=q[1]?q[1].split('&').filter(function(p){return p.indexOf('mt_hmr=')!==0;}):[];ps.push('mt_hmr='+t);l.setAttribute('href',q[0]+'?'+ps.join('&')+(u.length>1?'#'+u.slice(1).join('#'):''));}}}else if(m.data==='reload'){location.reload();}};})();\n";
const RELOAD_TAG: &str = "<script src=\"/__mt_reload.js\" defer></script>";
const HEARTBEAT_TICKS: u32 = 300; // 15s at 50ms sleep

pub(crate) fn serve_sse(mut stream: TcpStream, gen: &AtomicU64) {
    let hdr = "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\n\
               Cache-Control: no-cache\r\nConnection: keep-alive\r\n\
               X-Content-Type-Options: nosniff\r\n\r\n: ok\n\n";
    if stream.write_all(hdr.as_bytes()).is_err() || stream.flush().is_err() {
        return;
    }
    let mut seen = gen.load(Ordering::Acquire);
    let mut ticks: u32 = 0;
    loop {
        std::thread::sleep(Duration::from_millis(50));
        let cur = gen.load(Ordering::Acquire);
        if cur != seen {
            let single_css = (cur >> 1) == (seen >> 1).wrapping_add(1) && (cur & 1) == 1;
            seen = cur;
            ticks = 0;
            let msg: &[u8] = if single_css {
                b"data: css\n\n"
            } else {
                b"data: reload\n\n"
            };
            if stream.write_all(msg).is_err() || stream.flush().is_err() {
                break;
            }
            continue;
        }
        ticks += 1;
        if ticks >= HEARTBEAT_TICKS {
            ticks = 0;
            if stream.write_all(b": hb\n\n").is_err() || stream.flush().is_err() {
                break;
            }
        }
    }
}

pub(crate) fn inject_reload_script(body: Vec<u8>) -> Vec<u8> {
    let html = match String::from_utf8(body) {
        Ok(s) => s,
        Err(e) => return e.into_bytes(),
    };
    let lower = html.to_ascii_lowercase();
    let mut out = String::with_capacity(html.len() + RELOAD_TAG.len());
    if let Some(pos) = lower.rfind("</body>") {
        out.push_str(&html[..pos]);
        out.push_str(RELOAD_TAG);
        out.push_str(&html[pos..]);
    } else {
        out.push_str(&html);
        out.push_str(RELOAD_TAG);
    }
    out.into_bytes()
}

pub(crate) fn resolve_rel(decoded: &str) -> String {
    let trimmed = decoded.trim_start_matches('/');
    if trimmed.is_empty() {
        "index.html".to_owned()
    } else if trimmed.ends_with('/') {
        format!("{trimmed}index.html")
    } else {
        trimmed.to_owned()
    }
}

pub(crate) fn strip_baseurl<'a>(path: &'a str, base: &str) -> &'a str {
    if base.is_empty() || path == base {
        return if base.is_empty() { path } else { "/" };
    }
    path.strip_prefix(base)
        .filter(|r| r.starts_with('/'))
        .unwrap_or(path)
}

pub(crate) fn percent_decode(s: &str) -> Option<String> {
    let bytes = s.as_bytes();
    let mut out = Vec::with_capacity(bytes.len());
    let mut i = 0;
    while i < bytes.len() {
        if bytes[i] == b'%' {
            let hi = char::from(*bytes.get(i + 1)?).to_digit(16)?;
            let lo = char::from(*bytes.get(i + 2)?).to_digit(16)?;
            out.push(((hi << 4) | lo) as u8);
            i += 3;
        } else {
            out.push(bytes[i]);
            i += 1;
        }
    }
    String::from_utf8(out).ok()
}

pub(crate) fn mime_type(path: &str) -> &'static str {
    match path
        .rsplit('.')
        .next()
        .unwrap_or("")
        .to_ascii_lowercase()
        .as_str()
    {
        "html" | "htm" => "text/html; charset=utf-8",
        "css" => "text/css; charset=utf-8",
        "js" | "mjs" => "application/javascript; charset=utf-8",
        "json" => "application/json; charset=utf-8",
        "webmanifest" => "application/manifest+json; charset=utf-8",
        "xml" => "application/xml; charset=utf-8",
        "md" | "markdown" => "text/markdown; charset=utf-8",
        "txt" => "text/plain; charset=utf-8",
        "csv" => "text/csv; charset=utf-8",
        "map" => "application/json; charset=utf-8",
        "svg" => "image/svg+xml",
        "png" => "image/png",
        "jpg" | "jpeg" => "image/jpeg",
        "webp" => "image/webp",
        "avif" => "image/avif",
        "gif" => "image/gif",
        "ico" => "image/x-icon",
        "woff2" => "font/woff2",
        "woff" => "font/woff",
        "ttf" => "font/ttf",
        "otf" => "font/otf",
        "wasm" => "application/wasm",
        "pdf" => "application/pdf",
        "mp3" => "audio/mpeg",
        "mp4" => "video/mp4",
        "webm" => "video/webm",
        _ => "application/octet-stream",
    }
}
