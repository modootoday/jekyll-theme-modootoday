use std::path::Path;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::Arc;
use std::time::Duration;

use jekyll_modootoday_core::BuildConfig;
use jekyll_modootoday_render::build_site;

use crate::http::studio_diag::{collect_studio_snapshot, StudioState};
use crate::watch::{is_css_only_change, snapshot_paths};

/// Background polling thread rebuilding changed files and updating SSE/Studio state.
pub(crate) fn spawn_watcher(
    cfg: BuildConfig,
    baseurl: String,
    interval_ms: u64,
    gen: Arc<AtomicU64>,
    studio_state: Option<Arc<StudioState>>,
) {
    std::thread::spawn(move || {
        let tr_assets = cfg
            .theme_root
            .as_deref()
            .map(|r| Path::new(r).join("assets"));
        let (src_p, dst_p) = (Path::new(&cfg.source), Path::new(&cfg.destination));
        let mut prev = snapshot_paths(src_p, Some(dst_p), tr_assets.as_deref());
        let mut dirty_full = false;
        loop {
            std::thread::sleep(Duration::from_millis(interval_ms));
            let next = snapshot_paths(src_p, Some(dst_p), tr_assets.as_deref());
            if next == prev {
                continue;
            }
            let css_only = is_css_only_change(&prev, &next) && !dirty_full;
            prev = next;
            let build_err = build_site(&cfg).err().map(|e| e.to_string());
            if build_err.is_none() {
                dirty_full = false;
                let next_g = (gen.load(Ordering::Acquire) >> 1).wrapping_add(1);
                if let Some(ref st) = studio_state {
                    let sg = st.gen.load(Ordering::Acquire).wrapping_add(1);
                    let s = collect_studio_snapshot(src_p, dst_p, &baseurl, sg, None);
                    if let Ok(mut w) = st.snap.write() {
                        *w = s;
                    }
                    st.gen.store(sg, Ordering::Release);
                }
                gen.store((next_g << 1) | u64::from(css_only), Ordering::Release);
            } else {
                if !css_only {
                    dirty_full = true;
                }
                if let Some(ref st) = studio_state {
                    let sg = st.gen.load(Ordering::Acquire).wrapping_add(1);
                    let s = collect_studio_snapshot(src_p, dst_p, &baseurl, sg, build_err);
                    if let Ok(mut w) = st.snap.write() {
                        *w = s;
                    }
                    st.gen.store(sg, Ordering::Release);
                }
            }
        }
    });
}
