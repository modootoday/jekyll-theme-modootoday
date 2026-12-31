use std::fs;

use jekyll_modootoday_render::minify::{minify_html, minify_site_html};

#[test]
fn minify_html_preserves_verbatim_elements_and_strips_comments() {
    let raw = "<!doctype html>\n<html>\n<!-- drop me -->\n<body>\n<!--[if IE]>keep<![endif]-->\n\
        <p>  Hello   world  </p>\n<pre><code>line 1\n  line 2</code></pre>\n\
        <textarea>  keep  spaces  </textarea>\n<script>const x = \"  a  \";</script>\n\
        <style>p { content: \"  b  \"; }</style>\n</body>\n</html>";
    let out = minify_html(raw);
    assert!(!out.contains("drop me"));
    assert!(out.contains("<!--[if IE]>keep<![endif]-->"));
    assert!(out.contains("<pre><code>line 1\n  line 2</code></pre>"));
    assert!(out.contains("<textarea>  keep  spaces  </textarea>"));
    assert!(out.contains("<script>const x = \"  a  \";</script>"));
    assert!(out.contains("<style>p { content: \"  b  \"; }</style>"));
    assert!(out.len() < raw.len());
}

#[test]
fn minify_html_handles_multibyte_inline_spacing_comments_and_svg() {
    let raw = "<a가>hi</a가><p><a>Foo</a> <a>Bar</a></p><!-- <pre>  keep?  </pre> -->\
        <svg><title>T  1</title><text>A  B</text></svg><p>ok</p>";
    let out = minify_html(raw);
    assert!(out.contains("<a가>hi</a가>"), "{out}");
    assert!(out.contains("<a>Foo</a> <a>Bar</a>"), "{out}");
    assert!(!out.contains("keep?"), "{out}");
    assert!(out.contains("<title>T  1</title>"), "{out}");
    assert!(out.contains("<text>A  B</text>"), "{out}");
    assert!(out.contains("<p>ok</p>"), "{out}");
}

#[test]
fn minify_site_html_compacts_files_and_skips_symlinks() {
    let dir = std::env::temp_dir().join(format!("mt-minify-{}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    fs::create_dir_all(&dir).unwrap();
    let page = dir.join("index.html");
    let orig = "<html>\n  <body>\n    <p>   hello   </p>\n  </body>\n</html>\n";
    fs::write(&page, orig).unwrap();

    #[cfg(unix)]
    {
        let target = dir.join("outside.html");
        fs::write(&target, "<html>  <body>  x  </body>  </html>").unwrap();
        let _ = std::os::unix::fs::symlink(&target, dir.join("link.html"));
    }

    let count = minify_site_html(&dir.display().to_string()).unwrap();
    assert!(count >= 1);
    let min = fs::read_to_string(&page).unwrap();
    assert!(min.len() < orig.len());
    assert!(min.contains("<p> hello </p>"));
    let _ = fs::remove_dir_all(&dir);
}
