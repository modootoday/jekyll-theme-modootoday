#!/usr/bin/env bash
# Install a Playwright browser ($1, default chromium) with system deps, caching support, and bounded retries.
# A runner's preinstalled packages.microsoft.com apt source has returned 403, so it is disabled before retrying.
set -euo pipefail

browser="${1:-chromium}"
export PLAYWRIGHT_DOWNLOAD_CONNECTION_TIMEOUT="${PLAYWRIGHT_DOWNLOAD_CONNECTION_TIMEOUT:-60000}"

has_cached_browser() {
  local cache_dir="${PLAYWRIGHT_BROWSERS_PATH:-$HOME/.cache/ms-playwright}"
  [ "${PLAYWRIGHT_CACHE_HIT:-}" = "true" ] && [ -d "$cache_dir" ] && [ -n "$(find "$cache_dir" -maxdepth 2 -name "*${browser}*" -print -quit)" ]
}

disable_ms_apt() {
  echo "install-browser: disabling packages.microsoft.com apt sources before retry" >&2
  while IFS= read -r f; do
    [ -n "$f" ] && sudo mv "$f" "$f.disabled" || true
  done < <(grep -l "packages.microsoft.com" /etc/apt/sources.list.d/* 2>/dev/null || true)
}

wait_apt_lock() {
  if command -v apt-get >/dev/null 2>&1; then
    sudo apt-get -o DPkg::Lock::Timeout=180 -qq check >/dev/null 2>&1 || true
  fi
}

run_with_timeout() {
  local secs="$1"; shift
  if command -v timeout >/dev/null 2>&1; then
    timeout -k 10 "$secs" "$@"
  else
    "$@"
  fi
}

if has_cached_browser; then
  echo "install-browser: cache hit for ${browser}; installing OS deps only" >&2
  if run_with_timeout 300 npx playwright install-deps "$browser"; then
    exit 0
  fi
  wait_apt_lock
  disable_ms_apt
  run_with_timeout 300 npx playwright install-deps "$browser" && exit 0
  echo "install-browser: install-deps failed on cache hit; falling back to full install" >&2
  wait_apt_lock
fi

for attempt in 1 2 3; do
  if run_with_timeout 360 npx playwright install --with-deps "$browser"; then
    exit 0
  fi
  echo "install-browser: attempt ${attempt}/3 failed for ${browser}" >&2
  wait_apt_lock
  if [ "$attempt" -eq 1 ]; then
    disable_ms_apt
  fi
done

echo "install-browser: exhausted all 3 attempts for ${browser}" >&2
exit 1
