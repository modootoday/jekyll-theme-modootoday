use crate::args::{parse_depth, strip_bool, take_opt};
pub(crate) use crate::build_cfg::{apply_flags, make_build_cfg};

#[derive(Default)]
pub(crate) struct BuildFlags {
    pub flat_urls: bool,
    pub no_search: bool,
    pub no_twins: bool,
    pub no_diff_cache: bool,
    pub theme_shell: bool,
    pub emit_feeds: bool,
    pub no_feeds: bool,
    pub emit_vectors: bool,
    pub minify_html: bool,
    pub shard_depth: Option<u8>,
    pub baseurl: Option<String>,
    pub site_url: Option<String>,
    pub title: Option<String>,
    pub lang: Option<String>,
    pub preset: Option<String>,
    pub theme_root: Option<String>,
    pub css_dir: Option<String>,
}

pub(crate) fn take_build_flags(args: &[String]) -> Result<(BuildFlags, Vec<String>), (u8, String)> {
    let (flat_urls, rest) = strip_bool(args, "--flat-urls");
    let (no_search, rest) = strip_bool(&rest, "--no-search");
    let (no_twins, rest) = strip_bool(&rest, "--no-twins");
    let (no_diff_cache, rest) = strip_bool(&rest, "--no-diff-cache");
    let (theme_shell, rest) = strip_bool(&rest, "--theme-shell");
    let (emit_feeds, rest) = strip_bool(&rest, "--emit-feeds");
    let (no_feeds, rest) = strip_bool(&rest, "--no-feeds");
    let (emit_vectors, rest) = strip_bool(&rest, "--emit-vectors");
    let (minify_html, rest) = strip_bool(&rest, "--minify-html");
    let (baseurl, rest) = take_opt(&rest, "--baseurl")?;
    let (site_url, rest) = take_opt(&rest, "--site-url")?;
    let (title, rest) = take_opt(&rest, "--title")?;
    let (lang, rest) = take_opt(&rest, "--lang")?;
    let (preset, rest) = take_opt(&rest, "--preset")?;
    let (theme_root, rest) = take_opt(&rest, "--theme-root")?;
    let (css_dir, rest) = take_opt(&rest, "--css-dir")?;
    let (depth_opt, rest) = take_opt(&rest, "--shard-depth")?;
    let shard_depth = depth_opt.map(|s| parse_depth(&s)).transpose()?;
    Ok((
        BuildFlags {
            flat_urls,
            no_search,
            no_twins,
            no_diff_cache,
            theme_shell,
            emit_feeds,
            no_feeds,
            emit_vectors,
            minify_html,
            shard_depth,
            baseurl,
            site_url,
            title,
            lang,
            preset,
            theme_root,
            css_dir,
        },
        rest,
    ))
}
