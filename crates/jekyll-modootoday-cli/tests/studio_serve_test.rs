use std::io::{BufRead, BufReader, Read, Write};
use std::net::TcpStream;
use std::path::{Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

fn tmp_dir(label: &str) -> PathBuf {
    let ns = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let p = std::env::temp_dir().join(format!("jm-studio-{label}-{ns}"));
    std::fs::create_dir_all(&p).unwrap();
    p
}

fn bin() -> &'static str {
    env!("CARGO_BIN_EXE_jekyll-modootoday")
}

fn http_req(port: u16, method: &str, path: &str, extra_hdrs: &[(&str, &str)]) -> (String, String) {
    let mut s = TcpStream::connect(("127.0.0.1", port)).unwrap();
    s.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
    let mut req = format!("{method} {path} HTTP/1.1\r\n");
    let has_host = extra_hdrs
        .iter()
        .any(|(k, _)| k.eq_ignore_ascii_case("host"));
    if !has_host {
        req.push_str(&format!("Host: 127.0.0.1:{port}\r\n"));
    }
    for (k, v) in extra_hdrs {
        req.push_str(&format!("{k}: {v}\r\n"));
    }
    req.push_str("Connection: close\r\n\r\n");
    s.write_all(req.as_bytes()).unwrap();
    let mut buf = String::new();
    let _ = s.read_to_string(&mut buf);
    let (hdr, body) = buf.split_once("\r\n\r\n").unwrap_or((&buf, ""));
    (hdr.to_owned(), body.to_owned())
}

fn start_serve(src: &Path, dst: &Path, studio: bool) -> (Child, u16, serde_json::Value) {
    let mut cmd = Command::new(bin());
    cmd.args([
        "serve",
        "--source",
        src.to_str().unwrap(),
        "--dest",
        dst.to_str().unwrap(),
        "--host",
        "127.0.0.1",
        "--port",
        "0",
        "--interval-ms",
        "100",
    ]);
    if studio {
        cmd.arg("--studio");
    }
    let mut child = cmd
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .unwrap();
    let mut line = String::new();
    BufReader::new(child.stdout.take().unwrap())
        .read_line(&mut line)
        .unwrap();
    let val: serde_json::Value = serde_json::from_str(line.trim()).expect(&line);
    let url = val["data"]["url"].as_str().unwrap();
    let port: u16 = url
        .strip_prefix("http://127.0.0.1:")
        .unwrap()
        .split('/')
        .next()
        .unwrap()
        .parse()
        .unwrap();
    (child, port, val)
}

#[test]
fn studio_disabled_returns_404_and_omits_studio_url() {
    let (src, dst) = (tmp_dir("off-s"), tmp_dir("off-d"));
    std::fs::write(src.join("index.md"), "---\ntitle: Hi\n---\nHello.\n").unwrap();
    let (mut child, port, val) = start_serve(&src, &dst, false);
    assert!(val["data"]["studio_url"].is_null());
    let (h1, _) = http_req(port, "GET", "/__mt_studio/", &[]);
    let (h2, _) = http_req(port, "GET", "/__mt_studio/diagnostics.json", &[]);
    let (h3, _) = http_req(port, "GET", "/__mt_studio/events", &[]);
    let _ = child.kill();
    let _ = child.wait();
    assert!(h1.starts_with("HTTP/1.1 404"), "{h1}");
    assert!(h2.starts_with("HTTP/1.1 404"), "{h2}");
    assert!(h3.starts_with("HTTP/1.1 404"), "{h3}");
    let _ = (std::fs::remove_dir_all(&src), std::fs::remove_dir_all(&dst));
}

#[test]
fn studio_enabled_serves_diagnostics_sarif_csp_and_defends_host_origin() {
    let (src, dst) = (tmp_dir("on-s"), tmp_dir("on-d"));
    std::fs::write(
        src.join("index.md"),
        "---\ntitle: Home\n---\n[Bad](javascript:alert(1))\n\n{% raw %}\n\n```rust\nfn main() {}\n",
    )
    .unwrap();
    let (mut child, port, val) = start_serve(&src, &dst, true);
    let su = val["data"]["studio_url"].as_str().unwrap();
    assert!(su.contains("/__mt_studio/"));

    let (hh, html) = http_req(port, "GET", "/__mt_studio/", &[]);
    let (hj, js) = http_req(port, "GET", "/__mt_studio/studio.js", &[]);
    let (hd, json_s) = http_req(port, "GET", "/__mt_studio/diagnostics.json", &[]);
    let (hs, sarif_s) = http_req(port, "GET", "/__mt_studio/diagnostics.sarif", &[]);
    let (h_host, _) = http_req(
        port,
        "GET",
        "/__mt_studio/diagnostics.json",
        &[("Host", "evil.example:4000")],
    );
    let (h_orig, _) = http_req(
        port,
        "GET",
        "/__mt_studio/diagnostics.json",
        &[("Origin", "https://evil.example")],
    );
    let (h_null, _) = http_req(
        port,
        "GET",
        "/__mt_studio/diagnostics.json",
        &[("Origin", "null")],
    );
    let (h_ok_o, _) = http_req(
        port,
        "GET",
        "/__mt_studio/diagnostics.json",
        &[("Origin", &format!("http://127.0.0.1:{port}"))],
    );
    let (h_post, _) = http_req(port, "POST", "/__mt_studio/diagnostics.json", &[]);
    let (h_head, hb) = http_req(port, "HEAD", "/__mt_studio/diagnostics.json", &[]);
    let (h_sse_head, sb) = http_req(port, "HEAD", "/__mt_studio/events", &[]);
    let (h_dup_h, _) = http_req(
        port,
        "GET",
        "/__mt_studio/diagnostics.json",
        &[
            ("Host", "evil.example"),
            ("Host", &format!("127.0.0.1:{port}")),
        ],
    );
    let (h_dup_o, _) = http_req(
        port,
        "GET",
        "/__mt_studio/diagnostics.json",
        &[
            ("Origin", "https://evil.example"),
            ("Origin", &format!("http://127.0.0.1:{port}")),
        ],
    );

    let _ = child.kill();
    let _ = child.wait();
    let _ = (std::fs::remove_dir_all(&src), std::fs::remove_dir_all(&dst));

    assert!(
        hh.starts_with("HTTP/1.1 200") && hh.contains("Content-Security-Policy:"),
        "{hh}"
    );
    assert!(!html.contains("style=") && html.contains("/__mt_studio/studio.js"));
    assert!(hj.starts_with("HTTP/1.1 200") && !js.contains("innerHTML"));
    assert!(hd.starts_with("HTTP/1.1 200"), "{hd}");
    let diag: serde_json::Value = serde_json::from_str(&json_s).unwrap();
    let rules: Vec<&str> = diag["diagnostics"]
        .as_array()
        .unwrap()
        .iter()
        .filter_map(|d| d["rule"].as_str())
        .collect();
    assert!(rules.contains(&"md-components/unsafe-url"), "{rules:?}");
    assert!(rules.contains(&"md-components/unclosed-fence"), "{rules:?}");
    assert!(hs.starts_with("HTTP/1.1 200") && sarif_s.contains("2.1.0"));
    assert!(h_host.starts_with("HTTP/1.1 403"), "{h_host}");
    assert!(h_orig.starts_with("HTTP/1.1 403"), "{h_orig}");
    assert!(h_null.starts_with("HTTP/1.1 403"), "{h_null}");
    assert!(h_dup_h.starts_with("HTTP/1.1 403"), "{h_dup_h}");
    assert!(h_dup_o.starts_with("HTTP/1.1 403"), "{h_dup_o}");
    assert!(h_ok_o.starts_with("HTTP/1.1 200"), "{h_ok_o}");
    assert!(h_post.starts_with("HTTP/1.1 405"), "{h_post}");
    assert!(h_head.starts_with("HTTP/1.1 200") && hb.is_empty());
    assert!(h_sse_head.starts_with("HTTP/1.1 200") && sb.is_empty());
}

#[test]
fn studio_lint_skips_dotdirs_dst_symlinks_raw_and_supports_baseurl() {
    let (src, dst) = (tmp_dir("skip-s"), tmp_dir("skip-d"));
    std::fs::write(
        src.join("index.md"),
        "---\ntitle: OK\n---\n{% raw %}{{ x }}{% endraw %}\n{{ site.title }}\n",
    )
    .unwrap();
    std::fs::create_dir_all(src.join(".hidden")).unwrap();
    std::fs::write(src.join(".hidden/bad.md"), "[x](javascript:1)\n").unwrap();
    std::fs::write(
        src.join("flow.md"),
        "---\nhero: {title: X, visual: {c: chart}}\n---\nBody\n",
    )
    .unwrap();
    std::fs::write(
        src.join("ws.md"),
        "---\ntitle: W\n---\n[x]( javascript:1)\n",
    )
    .unwrap();
    #[cfg(unix)]
    std::os::unix::fs::symlink(src.join(".hidden/bad.md"), src.join("link.md")).unwrap();
    std::fs::write(src.join("_config.yml"), "baseurl: /docs\n").unwrap();
    let (mut child, port, val) = start_serve(&src, &dst, true);
    assert!(val["data"]["studio_url"]
        .as_str()
        .unwrap()
        .contains("/docs/__mt_studio/"));
    let (hd, json_s) = http_req(port, "GET", "/docs/__mt_studio/diagnostics.json", &[]);
    let _ = child.kill();
    let _ = child.wait();
    let _ = (std::fs::remove_dir_all(&src), std::fs::remove_dir_all(&dst));
    assert!(hd.starts_with("HTTP/1.1 200"), "{hd}");
    let diag: serde_json::Value = serde_json::from_str(&json_s).unwrap();
    let arr = diag["diagnostics"].as_array().unwrap();
    let has = |r| arr.iter().any(|d| d["rule"] == r);
    let has_fl = |f, r| arr.iter().any(|d| d["file"] == f && d["rule"] == r);
    assert!(has("md-components/hero-dynamic"), "{arr:?}");
    assert!(has_fl("ws.md", "md-components/unsafe-url"), "{arr:?}");
    assert!(
        has_fl("index.md", "md-components/liquid-fallback"),
        "{arr:?}"
    );
    assert!(!arr.iter().any(|d| d["file"].as_str().unwrap_or("").contains(".hidden") || d["file"] == "link.md"), "{arr:?}");
}

#[test]
fn studio_supports_ipv6_loopback_when_available() {
    if std::net::TcpListener::bind("[::1]:0").is_err() {
        return;
    }
    let (src, dst) = (tmp_dir("v6-s"), tmp_dir("v6-d"));
    std::fs::write(src.join("index.md"), "---\ntitle: V6\n---\nOk.\n").unwrap();
    let (src_s, dst_s) = (src.to_str().unwrap(), dst.to_str().unwrap());
    let args = [
        "serve", "--source", src_s, "--dest", dst_s, "--host", "::1", "--port", "0", "--studio",
    ];
    let mut c = Command::new(bin())
        .args(args)
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .unwrap();
    let mut ln = String::new();
    BufReader::new(c.stdout.take().unwrap())
        .read_line(&mut ln)
        .unwrap();
    let v: serde_json::Value = serde_json::from_str(ln.trim()).expect(&ln);
    let u = v["data"]["url"].as_str().unwrap();
    let port: u16 = u
        .strip_prefix("http://[::1]:")
        .unwrap()
        .split('/')
        .next()
        .unwrap()
        .parse()
        .unwrap();
    let mut s = TcpStream::connect(("::1", port)).unwrap();
    s.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
    let req = format!("GET /__mt_studio/diagnostics.json HTTP/1.1\r\nHost: [::1]:{port}\r\nOrigin: http://[::1]:{port}\r\nConnection: close\r\n\r\n");
    s.write_all(req.as_bytes()).unwrap();
    let mut buf = String::new();
    let _ = s.read_to_string(&mut buf);
    let _ = (
        c.kill(),
        c.wait(),
        std::fs::remove_dir_all(&src),
        std::fs::remove_dir_all(&dst),
    );
    assert!(buf.starts_with("HTTP/1.1 200"), "{buf}");
}
