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

pub(crate) fn take_opt(args: &[String], name: &str) -> (Option<String>, Vec<String>) {
    let prefix = format!("{name}=");
    let (mut val, mut rest, mut i) = (None, Vec::new(), 0);
    while i < args.len() {
        if let Some(v) = args[i].strip_prefix(&prefix) {
            val = Some(v.to_owned());
        } else if args[i] == name && i + 1 < args.len() {
            i += 1;
            val = Some(args[i].clone());
        } else {
            rest.push(args[i].clone());
        }
        i += 1;
    }
    (val, rest)
}

pub(crate) fn err_json(code: &str, msg: &str) -> String {
    serde_json::to_string(&Envelope::<serde_json::Value>::err(code, msg))
        .unwrap_or_else(|_| msg.to_owned())
}

#[derive(Default)]
pub(crate) struct MetaFlags {
    pub baseurl: Option<String>,
    pub title: Option<String>,
    pub lang: Option<String>,
    pub preset: Option<String>,
}

pub(crate) fn take_meta_flags(args: &[String]) -> (MetaFlags, Vec<String>) {
    let (baseurl, rest) = take_opt(args, "--baseurl");
    let (title, rest) = take_opt(&rest, "--title");
    let (lang, rest) = take_opt(&rest, "--lang");
    let (preset, rest) = take_opt(&rest, "--preset");
    (
        MetaFlags {
            baseurl,
            title,
            lang,
            preset,
        },
        rest,
    )
}

pub(crate) fn apply_meta(cfg: &mut jekyll_modootoday_core::BuildConfig, f: MetaFlags) {
    if let Some(b) = f.baseurl {
        cfg.baseurl = b;
    }
    if let Some(t) = f.title {
        cfg.title = t;
    }
    if let Some(l) = f.lang {
        cfg.lang = l;
    }
    if let Some(p) = f.preset {
        cfg.preset = p;
    }
}
