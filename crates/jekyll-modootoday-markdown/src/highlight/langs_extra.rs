use super::langs::{LangSpec, Mode};

const C: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["//"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"'",
    case_insensitive: false,
    keywords: "auto break case char const continue default do double else enum extern float for goto if inline int long register restrict return short signed sizeof static struct switch typedef union unsigned void volatile while",
    builtins: "NULL size_t ssize_t int8_t int32_t int64_t uint8_t uint32_t uint64_t bool true false printf malloc free sizeof",
};

const CPP: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["//"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"'",
    case_insensitive: false,
    keywords: "auto bool break case catch char class const constexpr continue default delete do double else enum explicit export extern float for friend goto if inline int long mutable namespace new noexcept operator override private protected public return short signed sizeof static struct switch template this throw try typedef typename union unsigned using virtual void volatile while",
    builtins: "nullptr true false std string vector map size_t cout endl unique_ptr shared_ptr",
};

const JAVA: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["//"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"'",
    case_insensitive: false,
    keywords: "abstract assert boolean break byte case catch char class const continue default do double else enum extends final finally float for if implements import instanceof int interface long native new package private protected public return short static super switch synchronized this throw throws transient try void volatile while",
    builtins: "true false null String Object Integer Long Double Boolean List Map Set System",
};

const KOTLIN: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["//"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"'",
    case_insensitive: false,
    keywords: "abstract as break by catch class companion const constructor continue crossinline data do else enum expect external false final finally for fun get if import in infix init inline inner interface internal is lateinit noinline null object open operator out override package private protected public reified return sealed set super suspend tailrec this throw true try typealias val var vararg when where while",
    builtins: "String Int Long Double Boolean Unit Any List Map Set println listOf mapOf",
};

const SWIFT: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["//"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"",
    case_insensitive: false,
    keywords: "actor as associatedtype async await break case catch class continue default defer do else enum extension fallthrough fileprivate final for func guard if import in init inout internal is let mutating open operator override private protocol public repeat rethrows return self Self static struct subscript super switch throw throws try typealias var where while",
    builtins: "true false nil String Int Double Bool Array Dictionary Set Optional print",
};

const CSHARP: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["//"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"'",
    case_insensitive: false,
    keywords: "abstract as async await base bool break byte case catch char checked class const continue decimal default delegate do double else enum event explicit extern finally fixed float for foreach get goto if implicit in int interface internal is lock long namespace new object operator out override params private protected public readonly record ref return sbyte sealed set short sizeof stackalloc static string struct switch this throw try typeof uint ulong unchecked unsafe ushort using var virtual void volatile while yield",
    builtins: "true false null Console Task List Dictionary String Int32 Boolean",
};

const PHP: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["//", "#"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"'",
    case_insensitive: false,
    keywords: "abstract array as break callable case catch class clone const continue declare default do echo else elseif empty enddeclare endfor endforeach endif endswitch endwhile eval exit extends final finally fn for foreach function global goto if implements include require isset list match namespace new or print private protected public readonly return static switch throw trait try unset use var while yield",
    builtins: "true false null self parent static strlen count array_map json_encode",
};

const TOML: LangSpec = LangSpec {
    mode: Mode::Config,
    line_comments: &["#"],
    block_comment: None,
    strings: b"\"'",
    case_insensitive: false,
    keywords: "",
    builtins: "true false",
};

const GRAPHQL: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["#"],
    block_comment: None,
    strings: b"\"",
    case_insensitive: false,
    keywords: "query mutation subscription fragment on type input enum interface union schema extend directive implements scalar repeatable",
    builtins: "true false null Int Float String Boolean ID",
};

const DOCKERFILE: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["#"],
    block_comment: None,
    strings: b"\"'",
    case_insensitive: true,
    keywords: "from run cmd label maintainer expose env add copy entrypoint volume user workdir arg onbuild stopsignal healthcheck shell",
    builtins: "AS",
};

const HCL: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &["#", "//"],
    block_comment: Some(("/*", "*/")),
    strings: b"\"",
    case_insensitive: false,
    keywords: "resource data variable output module provider terraform locals dynamic content lifecycle for_each count depends_on for in if else endif",
    builtins: "true false null string number bool list map object set any",
};

const LIQUID: LangSpec = LangSpec {
    mode: Mode::Code,
    line_comments: &[],
    block_comment: Some(("<!--", "-->")),
    strings: b"\"'",
    case_insensitive: false,
    keywords: "if elsif else endif unless endunless case when endcase for endfor in break continue assign capture endcapture include render layout comment endcomment raw endraw liquid echo cycle tablerow endtablerow increment decrement",
    builtins: "true false nil empty blank site page content forloop",
};

const INI: LangSpec = LangSpec {
    mode: Mode::Config,
    line_comments: &[";", "#"],
    block_comment: None,
    strings: b"\"'",
    case_insensitive: false,
    keywords: "",
    builtins: "true false yes no on off",
};

pub(crate) fn find_extra_spec(lang: &str) -> Option<&'static LangSpec> {
    match lang {
        "c" | "h" => Some(&C),
        "cpp" | "cc" | "cxx" | "hpp" => Some(&CPP),
        "java" => Some(&JAVA),
        "kotlin" | "kt" => Some(&KOTLIN),
        "swift" => Some(&SWIFT),
        "csharp" | "cs" => Some(&CSHARP),
        "php" => Some(&PHP),
        "toml" => Some(&TOML),
        "graphql" | "gql" => Some(&GRAPHQL),
        "dockerfile" | "docker" => Some(&DOCKERFILE),
        "hcl" | "terraform" | "tf" => Some(&HCL),
        "liquid" => Some(&LIQUID),
        "ini" | "cfg" => Some(&INI),
        _ => None,
    }
}
