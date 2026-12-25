use std::fmt;

/// Unified error type returned across all workspace crates.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum EngineError {
    InvalidInput(String),
    UnsafePath(String),
    SymlinkRejected(String),
    TooLarge { path: String, max_bytes: u64 },
    Io(String),
    Json(String),
    Internal(String),
}

impl EngineError {
    pub fn code(&self) -> &'static str {
        match self {
            Self::InvalidInput(_) => "invalid_input",
            Self::UnsafePath(_) => "unsafe_path",
            Self::SymlinkRejected(_) => "symlink_rejected",
            Self::TooLarge { .. } => "too_large",
            Self::Io(_) => "io_error",
            Self::Json(_) => "json_error",
            Self::Internal(_) => "internal_error",
        }
    }
}

impl fmt::Display for EngineError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::InvalidInput(m) => write!(f, "invalid input: {m}"),
            Self::UnsafePath(m) => write!(f, "unsafe path: {m}"),
            Self::SymlinkRejected(m) => write!(f, "symlink rejected: {m}"),
            Self::TooLarge { path, max_bytes } => {
                write!(f, "file exceeds {max_bytes} bytes: {path}")
            }
            Self::Io(m) => write!(f, "io error: {m}"),
            Self::Json(m) => write!(f, "json error: {m}"),
            Self::Internal(m) => write!(f, "internal error: {m}"),
        }
    }
}

impl std::error::Error for EngineError {}

impl From<std::io::Error> for EngineError {
    fn from(err: std::io::Error) -> Self {
        Self::Io(err.to_string())
    }
}

impl From<serde_json::Error> for EngineError {
    fn from(err: serde_json::Error) -> Self {
        Self::Json(err.to_string())
    }
}

pub type Result<T> = std::result::Result<T, EngineError>;
