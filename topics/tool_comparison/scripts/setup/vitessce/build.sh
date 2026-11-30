#!/usr/bin/env bash
# Build the Vitessce page bundle that serve_vitessce.py serves, from the npm packages pinned in package-lock.json.
# The same packages give the same files byte for byte. Needs Node.js with npm.
#
#   bash topics/tool_comparison/scripts/setup/vitessce/build.sh OUT_DIR
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
out="${1:?usage: build.sh OUT_DIR}"
work="$here/../../../env/js" # topics/tool_comparison/env/js: node_modules, not committed
mkdir -p "$work" "$out"
out="$(cd "$out" && pwd -P)" # absolute: the build runs in $work
cp "$here/package.json" "$here/package-lock.json" "$here/entry.js" "$work/"
cd "$work"
npm ci --no-audit --no-fund
./node_modules/.bin/esbuild entry.js --bundle --format=esm --splitting --minify --outdir="$out" --log-level=warning
echo "built $out"
