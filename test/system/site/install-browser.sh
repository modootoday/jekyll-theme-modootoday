#!/usr/bin/env bash
# Install a Playwright browser ($1, default chromium) with its system packages. A runner's preinstalled
# packages.microsoft.com source has answered 403, which fails apt-get update; then that source is set aside and it retries.
set -euo pipefail
browser="${1:-chromium}"
npx playwright install --with-deps "$browser" && exit 0
echo "install-browser: retrying without the packages.microsoft.com apt sources" >&2
for f in $(grep -l "packages.microsoft.com" /etc/apt/sources.list.d/* 2>/dev/null || true); do sudo mv "$f" "$f.disabled"; done
npx playwright install --with-deps "$browser"
