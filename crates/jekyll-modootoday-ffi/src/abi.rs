use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::panic::{catch_unwind, AssertUnwindSafe};

use jekyll_modootoday_core::{ABI_VERSION, ENGINE_VERSION};

use crate::envelope::{
    encode_err, handle_audit_site, handle_build_site, handle_precompute_index, handle_render_batch,
    handle_render_markdown, handle_transform_html,
};

fn into_c_string(s: String) -> *mut c_char {
    CString::new(s)
        .unwrap_or_else(|_| {
            CString::new(encode_err("invalid_utf8", "embedded NUL in response"))
                .expect("static JSON has no NUL")
        })
        .into_raw()
}

fn call_with_str(ptr: *const c_char, f: impl FnOnce(&str) -> String) -> *mut c_char {
    let res = catch_unwind(AssertUnwindSafe(|| {
        if ptr.is_null() {
            return encode_err("null_pointer", "input pointer must not be null");
        }
        // Safety: caller guarantees `ptr` is a valid NUL-terminated C string for this call.
        let cstr = unsafe { CStr::from_ptr(ptr) };
        match cstr.to_str() {
            Ok(s) => f(s),
            Err(err) => encode_err("invalid_utf8", &err.to_string()),
        }
    }));
    match res {
        Ok(s) => into_c_string(s),
        Err(_) => into_c_string(encode_err("panic", "native call panicked")),
    }
}

#[no_mangle]
pub extern "C" fn jekyll_modootoday_abi_version() -> u32 {
    ABI_VERSION
}

#[no_mangle]
pub extern "C" fn jekyll_modootoday_version() -> *mut c_char {
    let res = catch_unwind(|| into_c_string(ENGINE_VERSION.to_owned()));
    res.unwrap_or(std::ptr::null_mut())
}

/// # Safety
/// `ptr` must be null or originate from a string returned by this library.
#[no_mangle]
pub unsafe extern "C" fn jekyll_modootoday_free(ptr: *mut c_char) {
    if !ptr.is_null() {
        // Safety: caller guarantees `ptr` came from `CString::into_raw` in this library.
        unsafe {
            drop(CString::from_raw(ptr));
        }
    }
}

#[no_mangle]
pub extern "C" fn jekyll_modootoday_render_markdown(input: *const c_char) -> *mut c_char {
    call_with_str(input, handle_render_markdown)
}

#[no_mangle]
pub extern "C" fn jekyll_modootoday_render_batch(input_json: *const c_char) -> *mut c_char {
    call_with_str(input_json, handle_render_batch)
}

#[no_mangle]
pub extern "C" fn jekyll_modootoday_precompute_index(site_dir: *const c_char) -> *mut c_char {
    call_with_str(site_dir, handle_precompute_index)
}

#[no_mangle]
pub extern "C" fn jekyll_modootoday_audit_site(site_dir: *const c_char) -> *mut c_char {
    call_with_str(site_dir, handle_audit_site)
}

#[no_mangle]
pub extern "C" fn jekyll_modootoday_build_site(config_json: *const c_char) -> *mut c_char {
    call_with_str(config_json, handle_build_site)
}

#[no_mangle]
pub extern "C" fn jekyll_modootoday_transform_html(input_json: *const c_char) -> *mut c_char {
    call_with_str(input_json, handle_transform_html)
}
