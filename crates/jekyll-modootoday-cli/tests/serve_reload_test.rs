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

    // Static /__mt_reload.js serves EventSource client with CSS HMR + reload fallback.
    let reload_js = http_get("/acme/__mt_reload.js");
    assert!(reload_js.starts_with("HTTP/1.1 200 OK"), "{reload_js}");
    assert!(reload_js.contains("application/javascript"));
    assert!(reload_js.contains("EventSource('/__mt_reload')"));
    assert!(reload_js.contains("mt_hmr=") && reload_js.contains("location.reload()"));
    assert!(reload_js.contains("script-src 'self'"));

    // SSE stream emits `data: css` for .css/.scss edits and `data: reload` for .md edits.
    let mut sse = TcpStream::connect(("127.0.0.1", port)).unwrap();
    sse.set_read_timeout(Some(Duration::from_secs(3))).unwrap();
    write!(
        sse,
        "GET /acme/__mt_reload HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n"
    )
    .unwrap();
    let mut sr = BufReader::new(sse);
    let mut hdr = String::new();
    while sr.read_line(&mut hdr).unwrap_or(0) > 0 && !hdr.ends_with("\r\n\r\n") {}
    assert!(hdr.starts_with("HTTP/1.1 200 OK") && hdr.contains("text/event-stream"));
    let read_data = |r: &mut BufReader<TcpStream>| -> String {
        loop {
            let mut l = String::new();
            assert!(r.read_line(&mut l).unwrap() > 0, "SSE closed early");
            if l.starts_with("data: ") {
                return l;
            }
        }
    };
    fs::create_dir_all(src.join("assets/css")).unwrap();
    fs::write(src.join("assets/css/site.css"), "body{color:red}\n").unwrap();
    assert_eq!(read_data(&mut sr), "data: css\n");
    fs::write(src.join("assets/css/theme.SCSS"), "body{margin:0}\n").unwrap();
    assert_eq!(read_data(&mut sr), "data: css\n");
    fs::write(src.join("index.md"), "---\ntitle: Updated\n---\n# Hi\n").unwrap();
    assert_eq!(read_data(&mut sr), "data: reload\n");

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

#[test]
fn serve_once_with_theme_root_copies_assets_and_emits_feeds() {
    let theme = tmp_dir("theme");
    let src = tmp_dir("ssrc");
    let dst = tmp_dir("sdst");
    fs::create_dir_all(theme.join("assets/css")).unwrap();
    fs::write(theme.join("assets/css/theme.css"), "body{color:#111}").unwrap();
    fs::create_dir_all(src.join("assets/css")).unwrap();
    fs::write(src.join("assets/css/custom.css"), "body{margin:0}").unwrap();
    fs::write(
        src.join("index.md"),
        "---\ntitle: Standalone\n---\n# Hello\n",
    )
    .unwrap();

    let out = Command::new(bin())
        .args([
            "serve",
            &format!("--source={}", src.display()),
            &format!("--dest={}", dst.display()),
            &format!("--theme-root={}", theme.display()),
            "--site-url=https://docs.example",
            "--baseurl=/kb",
            "--theme-shell",
            "--port=0",
            "--once",
        ])
        .output()
        .unwrap();
    assert!(
        out.status.success(),
        "{}",
        String::from_utf8_lossy(&out.stderr)
    );
    let v: serde_json::Value = serde_json::from_slice(&out.stdout).unwrap();
    assert_eq!(v["ok"], true);
    assert!(dst.join("assets/css/theme.css").is_file());
    assert!(dst.join("assets/css/custom.css").is_file());
    assert!(dst.join("feed.xml").is_file());
    assert!(dst.join("feed.json").is_file());
    let robots = fs::read_to_string(dst.join("robots.txt")).unwrap();
    assert!(robots.contains("Sitemap: https://docs.example/kb/sitemap.xml"));

    // --no-feeds suppresses feed/robots generation even with --theme-shell.
    let dst2 = tmp_dir("sdst2");
    let out2 = Command::new(bin())
        .args([
            "build",
            src.to_str().unwrap(),
            dst2.to_str().unwrap(),
            "--theme-shell",
            "--no-feeds",
        ])
        .output()
        .unwrap();
    assert!(out2.status.success());
    assert!(!dst2.join("feed.xml").exists());
    assert!(!dst2.join("feed.json").exists());
    assert!(!dst2.join("robots.txt").exists());

    let _ = (
        fs::remove_dir_all(theme),
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(dst2),
    );
}

#[test]
fn cli_v211_flags_missing_opt_precompute_and_sarif_audit() {
    let src = tmp_dir("v211-src");
    let dst = tmp_dir("v211-dst");
    let css = tmp_dir("v211-css");
    fs::write(css.join("bundle.css"), "body{}").unwrap();
    fs::write(src.join("index.md"), "---\ntitle: Home\n---\n# Home\n").unwrap();

    // Trailing value-less option exits 2.
    let bad = Command::new(bin())
        .args([
            "build",
            src.to_str().unwrap(),
            dst.to_str().unwrap(),
            "--title",
        ])
        .output()
        .unwrap();
    assert_eq!(bad.status.code(), Some(2));

    // New build flags: --css-dir, --site-url, --no-twins, --no-diff-cache, --emit-vectors.
    let ok = Command::new(bin())
        .args([
            "build",
            src.to_str().unwrap(),
            dst.to_str().unwrap(),
            "--theme-shell",
            "--site-url=https://kb.example",
            &format!("--css-dir={}", css.display()),
            "--no-twins",
            "--no-diff-cache",
            "--emit-vectors",
        ])
        .output()
        .unwrap();
    assert!(
        ok.status.success(),
        "{}",
        String::from_utf8_lossy(&ok.stderr)
    );
    assert!(!dst.join("index.md").exists());
    assert!(dst.join("assets/css/bundle.css").is_file());
    assert!(dst.join("search-vec.json").is_file());
    assert!(fs::read_to_string(dst.join("index.html"))
        .unwrap()
        .contains("https://kb.example/"));

    // Atomic precompute writes build_index.json.
    let out_idx = dst.join("precomputed.json");
    let pre = Command::new(bin())
        .args([
            "precompute",
            src.to_str().unwrap(),
            &format!("--out={}", out_idx.display()),
        ])
        .output()
        .unwrap();
    assert!(pre.status.success() && out_idx.is_file());

    // Audit --report=sarif returns valid SARIF 2.1.0 JSON.
    let sar = Command::new(bin())
        .args(["audit", dst.to_str().unwrap(), "--report=sarif"])
        .output()
        .unwrap();
    let v: serde_json::Value = serde_json::from_slice(&sar.stdout).unwrap();
    assert_eq!(v["version"], "2.1.0");

    let _ = (
        fs::remove_dir_all(src),
        fs::remove_dir_all(dst),
        fs::remove_dir_all(css),
    );
}
