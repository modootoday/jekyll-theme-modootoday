use jekyll_modootoday_core::Envelope;

pub(crate) fn parse_depth(raw: &str) -> Result<u8, (u8, String)> {
    let d = raw
        .parse::<u8>()
        .map_err(|_| (2, err_json("invalid_input", "invalid --shard-depth")))?;
    if d > 2 {
        return Err((
            2,
            err_json("invalid_input", "--shard-depth must be 0, 1, or 2"),
        ));
    }
    Ok(d)
}

pub(crate) fn strip_bool(args: &[String], flag: &str) -> (bool, Vec<String>) {
    let (mut found, mut rest) = (false, Vec::with_capacity(args.len()));
    for a in args {
        if a == flag {
            found = true;
        } else {
            rest.push(a.clone());
        }
    }
    (found, rest)
}

/// Parses `--name=value` or `--name value`, returning exit code `2` on trailing missing value.
pub(crate) fn take_opt(
    args: &[String],
    name: &str,
) -> Result<(Option<String>, Vec<String>), (u8, String)> {
    let prefix = format!("{name}=");
    let (mut val, mut rest, mut i) = (None, Vec::new(), 0);
    while i < args.len() {
        if let Some(v) = args[i].strip_prefix(&prefix) {
            val = Some(v.to_owned());
        } else if args[i] == name {
            if i + 1 >= args.len() {
                return Err((
                    2,
                    err_json("invalid_input", &format!("{name} requires a value")),
                ));
            }
            i += 1;
            val = Some(args[i].clone());
        } else {
            rest.push(args[i].clone());
        }
        i += 1;
    }
    Ok((val, rest))
}

pub(crate) fn err_json(code: &str, msg: &str) -> String {
    serde_json::to_string(&Envelope::<serde_json::Value>::err(code, msg))
        .unwrap_or_else(|_| msg.to_owned())
}

pub(crate) fn atomic_write_file(dest: &str, bytes: &[u8]) -> Result<(), (u8, String)> {
    let target = std::path::Path::new(dest);
    let reject = |p: &std::path::Path| {
        if std::fs::symlink_metadata(p).is_ok_and(|m| m.file_type().is_symlink()) {
            return Err((
                1,
                err_json("symlink_rejected", &format!("symlink: {}", p.display())),
            ));
        }
        Ok(())
    };
    reject(target)?;
    let parent = target
        .parent()
        .filter(|p| !p.as_os_str().is_empty())
        .unwrap_or_else(|| std::path::Path::new("."));
    reject(parent)?;
    std::fs::create_dir_all(parent).map_err(|e| (1, e.to_string()))?;
    let canon_parent = std::fs::canonicalize(parent).map_err(|e| (1, e.to_string()))?;
    let file_name = target
        .file_name()
        .ok_or_else(|| (2, err_json("invalid_input", "invalid --out file name")))?;
    let final_target = canon_parent.join(file_name);
    reject(&final_target)?;
    let tmp = canon_parent.join(format!(".precompute.tmp.{}", std::process::id()));
    std::fs::write(&tmp, bytes).map_err(|e| (1, e.to_string()))?;
    #[cfg(windows)]
    if final_target.exists() {
        let _ = std::fs::remove_file(&final_target);
    }
    std::fs::rename(&tmp, &final_target).map_err(|e| (1, e.to_string()))
}
