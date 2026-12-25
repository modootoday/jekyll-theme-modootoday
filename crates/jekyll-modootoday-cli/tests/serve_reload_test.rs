use std::fs;
use std::io::{BufRead, BufReader, Read, Write};
use std::net::TcpStream;
use std::process::{Command, Stdio};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-reload-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

fn bin() -> &'static str {
    env!("CARGO_BIN_EXE_jekyll-modootoday")
}

#[test]
fn config_yml_defaults_and_loopback_reload_js_injection() {
    let src = tmp_dir("src");
    let dst = tmp_dir("dst");
    fs::write(
        src.join("_config.yml"),
        "title: \"Acme Docs\" # site name\n\
         lang: 'ko'\n\
         baseurl: \"/acme\"\n\
         modootoday:\n  preset: studio # active\n",
    )
    .unwrap();
    fs::write(
        src.join("index.md"),
        "---\ntitle: 시작\n---\n# 안녕하세요\n\n## 첫째\n\n## 둘째\n",
    )
    .unwrap();

    let mut child = Command::new(bin())
        .args([
            "serve",
            &format!("--source={}", src.display()),
            &format!("--dest={}", dst.display()),
            "--port=0",
            "--interval-ms=50",
            "--theme-shell",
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
    assert!(url.ends_with("/acme/"), "expected /acme/ baseurl in {url}");
    let port: u16 = url
        .trim_start_matches("http://127.0.0.1:")
        .trim_end_matches("/acme/")
        .parse()
        .unwrap();

    // _site artifact on disk must NOT contain injected loopback reload script.
    let disk_html = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(disk_html.contains("Acme Docs"), "{disk_html}");
    assert!(disk_html.contains("lang=\"ko\""), "{disk_html}");
    assert!(disk_html.contains("data-preset=\"studio\""), "{disk_html}");
    assert!(disk_html.contains("/acme/assets/css/modootoday/presets/studio.css"));
    assert!(!disk_html.contains("/__mt_reload.js"));

    let http_get = |path: &str| {
        let mut s = TcpStream::connect(("127.0.0.1", port)).unwrap();
        s.set_read_timeout(Some(Duration::from_secs(3))).unwrap();
        write!(
            s,
            "GET {path} HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n"
        )
        .unwrap();
        let mut resp = String::new();
        s.read_to_string(&mut resp).unwrap();
        resp
    };

    // Loopback HTML response injects deferred external script tag before </body>.
    let served_html = http_get("/acme/");
    assert!(served_html.starts_with("HTTP/1.1 200 OK"), "{served_html}");
    assert!(served_html.contains("<script src=\"/__mt_reload.js\" defer></script></body>"));

    // Static /__mt_reload.js serves EventSource client under strict CSP.
    let reload_js = http_get("/acme/__mt_reload.js");
    assert!(reload_js.starts_with("HTTP/1.1 200 OK"), "{reload_js}");
    assert!(reload_js.contains("application/javascript"));
    assert!(reload_js.contains("EventSource('/__mt_reload')"));
    assert!(reload_js.contains("script-src 'self'"));

    let _ = child.kill();
    let _ = child.wait();

    // Explicit CLI flags override _config.yml defaults.
    let out = Command::new(bin())
        .args([
            "build",
            src.to_str().unwrap(),
            dst.to_str().unwrap(),
            "--theme-shell",
            "--title=Override",
            "--lang=en",
            "--baseurl=/ovr",
            "--preset=terminal",
        ])
        .output()
        .unwrap();
    assert!(out.status.success());
    let over_html = fs::read_to_string(dst.join("index.html")).unwrap();
    assert!(over_html.contains("Override") && over_html.contains("lang=\"en\""));
    assert!(over_html.contains("data-preset=\"terminal\""));
    assert!(over_html.contains("/ovr/assets/css/modootoday/presets/terminal.css"));
    assert!(!over_html.contains("/__mt_reload.js"));

    let _ = (fs::remove_dir_all(src), fs::remove_dir_all(dst));
}
