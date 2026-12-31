use std::fs;
use std::io::{BufRead, BufReader, Read, Write};
use std::net::TcpStream;
use std::process::{Command, Stdio};
use std::time::Duration;

fn bin() -> &'static str {
    env!("CARGO_BIN_EXE_jekyll-modootoday")
}

fn http_get(port: u16, path: &str, accept_enc: &str) -> (String, Vec<u8>) {
    let mut s = TcpStream::connect(("127.0.0.1", port)).unwrap();
    s.set_read_timeout(Some(Duration::from_secs(3))).unwrap();
    let req = format!(
        "GET {path} HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nAccept-Encoding: {accept_enc}\r\nConnection: close\r\n\r\n"
    );
    s.write_all(req.as_bytes()).unwrap();
    let mut buf = Vec::new();
    s.read_to_end(&mut buf).unwrap();
    let split = buf.windows(4).position(|w| w == b"\r\n\r\n").unwrap();
    (
        String::from_utf8_lossy(&buf[..split]).to_string(),
        buf[split + 4..].to_vec(),
    )
}

#[test]
fn serve_negotiates_br_and_gz_sidecars_and_rejects_symlinks() {
    let base = std::env::temp_dir().join(format!("mt-enc-serve-{}", std::process::id()));
    let src = base.join("src");
    let dst = base.join("dst");
    let _ = fs::remove_dir_all(&base);
    fs::create_dir_all(&src).unwrap();
    fs::create_dir_all(&dst).unwrap();
    fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();
    fs::write(src.join("app.css"), b"body{color:red}").unwrap();

    let mut child = Command::new(bin())
        .args([
            "serve",
            &format!("--source={}", src.display()),
            &format!("--dest={}", dst.display()),
            "--port=0",
            "--interval-ms=5000",
        ])
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .spawn()
        .unwrap();

    let mut line = String::new();
    BufReader::new(child.stdout.take().unwrap())
        .read_line(&mut line)
        .unwrap();
    let started: serde_json::Value = serde_json::from_str(&line).unwrap();
    let url = started["data"]["url"].as_str().unwrap();
    let port: u16 = url
        .trim_start_matches("http://127.0.0.1:")
        .trim_end_matches('/')
        .parse()
        .unwrap();

    fs::write(dst.join("app.css"), b"body{color:red}").unwrap();
    fs::write(dst.join("app.css.br"), b"BRBYTES").unwrap();
    fs::write(dst.join("app.css.gz"), b"GZBYTES").unwrap();
    fs::write(dst.join("sym.css"), b"body{color:blue}").unwrap();
    #[cfg(unix)]
    std::os::unix::fs::symlink(dst.join("app.css.br"), dst.join("sym.css.br")).unwrap();

    let (hdr_br, body_br) = http_get(port, "/app.css", "gzip, deflate, br");
    assert!(hdr_br.contains("Content-Encoding: br"), "{hdr_br}");
    assert!(hdr_br.contains("Vary: Accept-Encoding"), "{hdr_br}");
    assert!(hdr_br.contains("Content-Type: text/css"), "{hdr_br}");
    assert_eq!(body_br, b"BRBYTES");

    let (hdr_gz, body_gz) = http_get(port, "/app.css", "br;q=0, gzip");
    assert!(hdr_gz.contains("Content-Encoding: gzip"), "{hdr_gz}");
    assert_eq!(body_gz, b"GZBYTES");

    let (hdr_qcase, body_qcase) = http_get(port, "/app.css", "br;Q=0, gzip");
    assert!(hdr_qcase.contains("Content-Encoding: gzip"), "{hdr_qcase}");
    assert_eq!(body_qcase, b"GZBYTES");

    let (hdr_pref, body_pref) = http_get(port, "/app.css", "br;q=0.5, gzip;q=0.9");
    assert!(hdr_pref.contains("Content-Encoding: gzip"), "{hdr_pref}");
    assert_eq!(body_pref, b"GZBYTES");

    let (hdr_id, body_id) = http_get(port, "/app.css", "identity");
    assert!(!hdr_id.contains("Content-Encoding:"), "{hdr_id}");
    assert!(hdr_id.contains("Vary: Accept-Encoding"), "{hdr_id}");
    assert_eq!(body_id, b"body{color:red}");

    // Repeated Accept-Encoding header lines should comma-join.
    let mut s = TcpStream::connect(("127.0.0.1", port)).unwrap();
    s.set_read_timeout(Some(Duration::from_secs(3))).unwrap();
    s.write_all(format!("GET /app.css HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nAccept-Encoding: gzip\r\nAccept-Encoding: br;Q=0\r\nConnection: close\r\n\r\n").as_bytes()).unwrap();
    let mut buf = Vec::new();
    s.read_to_end(&mut buf).unwrap();
    let split = buf.windows(4).position(|w| w == b"\r\n\r\n").unwrap();
    let hdr_multi = String::from_utf8_lossy(&buf[..split]).to_string();
    assert!(hdr_multi.contains("Content-Encoding: gzip"), "{hdr_multi}");
    assert_eq!(&buf[split + 4..], b"GZBYTES");

    let (hdr_sym, body_sym) = http_get(port, "/sym.css", "br");
    assert!(!hdr_sym.contains("Content-Encoding: br"), "{hdr_sym}");
    assert_eq!(body_sym, b"body{color:blue}");

    let _ = child.kill();
    let _ = child.wait();
    let _ = fs::remove_dir_all(&base);
}
