#[derive(Debug, Clone, Copy)]
pub(crate) enum Mode {
    Code,
    Markup,
    Css,
    Yaml,
    Config,
    Json,
}

#[derive(Debug, Clone, Copy)]
pub(crate) struct LangSpec {
    pub mode: Mode,
    pub line_comments: &'static [&'static str],
    pub block_comment: Option<(&'static str, &'static str)>,
    pub strings: &'static [u8],
    pub case_insensitive: bool,
    pub keywords: &'static str,
    pub builtins: &'static str,
}

const SH: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["#"],
    block_comment: None,
    strings: b"\"'",
    case_insensitive: false,
    keywords:
        "if then else elif fi for while do done case esac in function return export local exit",
    builtins:
        "echo cd ls cat grep sed awk curl git ruby bundle cargo npm node printf test true false",
};

const RUBY: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["#"],
    block_comment: None,
    strings: b"\"'",
    case_insensitive: false,
    keywords: "def end class module if elsif else unless case when while until for in do begin rescue ensure return yield require include extend private public attr_reader",
    builtins: "true false nil self super puts print raise File Dir Hash Array String",
};

const JS: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["//"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"'`",
    case_insensitive: false,
    keywords: "const let var function return if else for while switch case break continue import export from default class extends new async await try catch finally throw type interface",
    builtins: "true false null undefined this console document window Promise Array Object JSON Math",
};

const JSON: LangSpec = LangSpec {
    mode: Mode::Json,
    line_comments: &[],
    block_comment: None,
    strings: b"\"",
    case_insensitive: false,
    keywords: "",
    builtins: "true false null",
};

const YAML: LangSpec = LangSpec {
    mode: Mode::Yaml,
    line_comments: &["#"],
    block_comment: None,
    strings: b"\"'",
    case_insensitive: false,
    keywords: "",
    builtins: "true false null yes no",
};

const RUST: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["//"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"",
    case_insensitive: false,
    keywords: "fn let mut const pub use mod struct enum impl trait for in while loop if else match return where type as ref move async await crate super",
    builtins: "true false self Self Some None Ok Err Option Result String Vec usize u8 u32 u64 i32 bool str",
};

const PYTHON: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["#"],
    block_comment: None,
    strings: b"\"'",
    case_insensitive: false,
    keywords: "def class return if elif else for while in import from as try except finally with pass break continue yield lambda and or not async await raise",
    builtins: "True False None print len range dict list set str int float bool self",
};

const MARKUP: LangSpec = LangSpec {
    mode: Mode::Markup,
    line_comments: &[],
    block_comment: Some(("<!--", "-->")),
    strings: b"\"'",
    case_insensitive: false,
    keywords: "",
    builtins: "",
};

const CSS: LangSpec = LangSpec {
    mode: Mode::Css,
    line_comments: &[],
    block_comment: Some(("/*", "*/")),
    strings: b"\"'",
    case_insensitive: false,
    keywords: "@media @import @layer @keyframes @include @mixin @use",
    builtins: "none auto block flex grid inline solid transparent inherit",
};

const GO: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["//"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"'`",
    case_insensitive: false,
    keywords: "package import func var const type struct interface map chan go defer return if else for range switch case default select break continue",
    builtins: "true false nil error string int bool byte make len append fmt",
};

const SQL: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["--"],
    block_comment: Some(("/*", "*/")),
    strings: b"'\"",
    case_insensitive: true,
    keywords: "select from where insert into values update set delete create table drop alter join left right inner on group by order limit and or not as distinct having union index",
    builtins: "null true false count sum avg min max coalesce int text varchar boolean",
};

pub(crate) fn find_spec(lang: &str) -> Option<&'static LangSpec> {
    match lang {
        "sh" | "bash" | "zsh" | "shell" | "console" => Some(&SH),
        "ruby" | "rb" => Some(&RUBY),
        "js" | "javascript" | "ts" | "typescript" => Some(&JS),
        "json" => Some(&JSON),
        "yaml" | "yml" => Some(&YAML),
        "rust" | "rs" => Some(&RUST),
        "python" | "py" => Some(&PYTHON),
        "html" | "xml" => Some(&MARKUP),
        "css" | "scss" => Some(&CSS),
        "go" => Some(&GO),
        "sql" => Some(&SQL),
        _ => super::langs_extra::find_extra_spec(lang),
    }
}
