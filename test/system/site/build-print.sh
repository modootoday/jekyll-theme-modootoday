#!/usr/bin/env bash
# Build the print PDF fixture (test/fixtures/sites/print) into $1 (default ROOT/pkg/print) for audit/features/print-pdf.mjs.
set -euo pipefail
root="$(cd "$(dirname "$0")/../../.." && pwd)"
out="$(realpath -m "${1:-$root/pkg/print}")"
src="$root/test/fixtures/sites/print"
cd "$root"
rm -rf "$out"
bundle exec jekyll build -q -s "$src" -d "$out"
