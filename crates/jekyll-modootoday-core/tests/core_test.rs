use std::fs;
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
    symlink(outside.join("secret.md"), dir.join("link.md")).unwrap();

    let safe = SafeRoot::open(&dir).unwrap();
    assert_eq!(safe.read_utf8("ok.md", 64).unwrap(), "hello");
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
