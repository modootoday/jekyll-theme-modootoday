use std::io::Write;
use std::net::TcpStream;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::RwLock;
use std::time::Duration;

use super::studio_diag::StudioSnapshot;

pub(crate) const STUDIO_HTML: &str = "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">\
<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">\
<title>Modootoday Studio</title></head><body>\
<main><h1>Modootoday Studio Diagnostics</h1><p id=\"mt-st-status\">Connecting...</p>\
<table><thead><tr><th>Severity</th><th>Rule</th><th>File</th><th>Line</th><th>Message</th></tr></thead>\
<tbody id=\"mt-st-rows\"></tbody></table></main>\
<script src=\"/__mt_studio/studio.js\" defer></script></body></html>\n";

pub(crate) const STUDIO_JS: &str = "(function(){\
var st=document.getElementById('mt-st-status'),tb=document.getElementById('mt-st-rows');\
function draw(d){st.textContent='gen '+d.generation+' | build '+(d.build_ok?'ok':'error')+' | errors '+d.audit_errors+' | warnings '+d.audit_warnings+' | items '+d.diagnostics.length;\
var f=document.createDocumentFragment();for(var i=0;i<d.diagnostics.length;i++){var x=d.diagnostics[i],tr=document.createElement('tr');\
var cols=[x.severity,x.rule,x.file,String(x.line),x.message];for(var j=0;j<cols.length;j++){var td=document.createElement('td');td.textContent=cols[j];tr.appendChild(td);}f.appendChild(tr);}tb.replaceChildren(f);}\
function load(){fetch('/__mt_studio/diagnostics.json',{cache:'no-store'}).then(function(r){return r.json();}).then(draw).catch(function(){st.textContent='Disconnected';});}\
var es=new EventSource('/__mt_studio/events');es.onmessage=load;load();})();\n";

const HEARTBEAT_TICKS: u32 = 300;

pub(crate) fn serve_studio_sse(
    stream: &mut TcpStream,
    gen: &AtomicU64,
    snap: &RwLock<StudioSnapshot>,
) {
    let hdr = "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\n\
               Cache-Control: no-cache\r\nConnection: keep-alive\r\n\
               X-Content-Type-Options: nosniff\r\n\r\n: ok\n\n";
    if stream.write_all(hdr.as_bytes()).is_err() || stream.flush().is_err() {
        return;
    }
    let (mut seen, mut ticks) = (gen.load(Ordering::Acquire), 0u32);
    loop {
        std::thread::sleep(Duration::from_millis(50));
        let cur = gen.load(Ordering::Acquire);
        if cur != seen {
            seen = cur;
            ticks = 0;
            let payload = snap.read().ok().map_or_else(
                || "{}".to_owned(),
                |s| {
                    serde_json::json!({
                        "generation": s.generation,
                        "build_ok": s.build_ok,
                        "audit_errors": s.audit_errors,
                        "audit_warnings": s.audit_warnings,
                        "diagnostics_count": s.diagnostics.len(),
                    })
                    .to_string()
                },
            );
            let msg = format!("data: {payload}\n\n");
            if stream.write_all(msg.as_bytes()).is_err() || stream.flush().is_err() {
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
