use std::fs;
#[cfg(unix)]
use std::os::unix::fs::symlink;
use std::time::{SystemTime, UNIX_EPOCH};

use jekyll_modootoday_core::{
    escape_html, sha256_hex, validate_rel_path, EngineError, SafeRoot, StringInterner, ABI_VERSION,
};

fn tmp_dir(label: &str) -> std::path::PathBuf {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let dir = std::env::temp_dir().join(format!("jm-core-{label}-{nanos}"));
    fs::create_dir_all(&dir).unwrap();
    dir
}

#[test]
fn abi_and_hash_and_escape_work() {
    assert_eq!(ABI_VERSION, 1);
    assert_eq!(
        sha256_hex(b"hello"),
        "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"
    );
    assert_eq!(
        escape_html("<a href=\"x\">'&'</a>"),
        "&lt;a href=&quot;x&quot;&gt;&#39;&amp;&#39;&lt;/a&gt;"
    );
}

#[test]
fn interner_deduplicates_with_u32_ids() {
    let mut arena = StringInterner::new();
    let a = arena.intern("/guide/");
    let b = arena.intern("/api/");
    let a2 = arena.intern("/guide/");
    assert_eq!(a, a2);
    assert_ne!(a, b);
    assert_eq!(arena.get(a), Some("/guide/"));
    assert_eq!(arena.lookup("/api/"), Some(b));
    assert_eq!(arena.len(), 2);
}

#[test]
fn safe_root_rejects_traversal_symlinks_and_oversized_files() {
    for bad in [
        "",
        "../secret",
        "/../etc/passwd",
        "a\\b",
        "a\0b",
        "a//b",
        "a/./b",
    ] {
        assert!(
            validate_rel_path(bad).is_err(),
            "expected error for {bad:?}"
        );
    }
    let dir = tmp_dir("sec");
    let outside = tmp_dir("out");
    fs::write(outside.join("secret.md"), "TOP SECRET").unwrap();
    fs::write(dir.join("ok.md"), "hello").unwrap();
    #[cfg(unix)]
    symlink(outside.join("secret.md"), dir.join("link.md")).unwrap();

    let safe = SafeRoot::open(&dir).unwrap();
    assert_eq!(safe.read_utf8("ok.md", 64).unwrap(), "hello");
    #[cfg(unix)]
    assert!(matches!(
        safe.read_utf8("link.md", 64),
        Err(EngineError::SymlinkRejected(_))
    ));
    assert!(matches!(
        safe.read_utf8("ok.md", 2),
        Err(EngineError::TooLarge { .. })
    ));
    let _ = fs::remove_dir_all(dir);
    let _ = fs::remove_dir_all(outside);
}

#[test]
fn safe_root_caches_dirs_and_rejects_symlink_leaf_in_cached_dir() {
    let dir = tmp_dir("cache");
    let outside = tmp_dir("cache-out");
    fs::create_dir_all(dir.join("docs/sub")).unwrap();
    fs::write(dir.join("docs/sub/a.md"), "alpha").unwrap();
    fs::write(dir.join("docs/sub/b.md"), "beta").unwrap();
    fs::write(outside.join("secret.md"), "nope").unwrap();

    let safe = SafeRoot::open(&dir).unwrap();
    assert_eq!(safe.cached_dir_count(), 1);
    assert_eq!(safe.read_utf8("docs/sub/a.md", 64).unwrap(), "alpha");
    let after_first = safe.cached_dir_count();
    assert!(after_first >= 3, "expected root + docs + docs/sub cached");
    assert_eq!(safe.read_utf8("docs/sub/b.md", 64).unwrap(), "beta");
    assert_eq!(safe.cached_dir_count(), after_first);

    // Symlinked leaf added inside an already-cached dir must still be rejected.
    #[cfg(unix)]
    {
        symlink(outside.join("secret.md"), dir.join("docs/sub/evil.md")).unwrap();
        assert!(matches!(
            safe.read_utf8("docs/sub/evil.md", 64),
            Err(EngineError::SymlinkRejected(_))
        ));
        assert!(matches!(
            safe.prepare_output("docs/sub/evil.md"),
            Err(EngineError::SymlinkRejected(_))
        ));
    }

    // Atomic write succeeds for nested paths inside verified root.
    safe.write_atomic("docs/sub/out.html", b"<p>ok</p>")
        .unwrap();
    assert_eq!(
        safe.read_utf8("docs/sub/out.html", 64).unwrap(),
        "<p>ok</p>"
    );

    // Symlinked directory must be rejected.
    #[cfg(unix)]
    {
        symlink(&outside, dir.join("escape")).unwrap();
        assert!(matches!(
            safe.read_utf8("escape/secret.md", 64),
            Err(EngineError::SymlinkRejected(_))
        ));
    }

    let _ = fs::remove_dir_all(dir);
    let _ = fs::remove_dir_all(outside);
}
