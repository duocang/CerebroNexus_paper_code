#!/usr/bin/env bash
# Capture the Viewer and Builder states and draw the interface figures.
#
#   bash topics/interface_figures/run.sh <all|capture|figures> --ref <branch|tag|sha> [--cerebro-repo DIR] [--allow-dirty]
#   bash topics/interface_figures/run.sh redraw     # draw and check from committed results/ (needs neither large data nor --ref)
set -euo pipefail
case "${1:-}" in
  help | -h | --help | "")
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ -z "${1:-}" ] && exit 2 || exit 0
    ;;
esac
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="$1"; shift
case "$step" in all | capture | figures | redraw) ;; *)
  echo "Usage: run.sh <all|capture|figures|redraw> [--ref <ref>]" >&2
  exit 2
  ;;
esac
work="${INTERFACE_WORK:-$HOME/.cache/cerebronexus-interface}"

if [ "$step" = redraw ]; then
  Rscript "$here/scripts/figures.R" "$here/results/inputs" "$here/results/captures" "$here/figures"
  Rscript "$here/../_shared/check_figures.R" "$here/figures"
  exit 0
fi

export CEREBRO_LARGE_CACHE="${CEREBRO_LARGE_CACHE:-${CNX_LARGE_EXAMPLES:-}}"
: "${CEREBRO_LARGE_CACHE:?Set CEREBRO_LARGE_CACHE (or CNX_LARGE_EXAMPLES) to the data folder (data/ of this repository)}"
export LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8 LANGUAGE=en
export R_BROWSER=true BROWSER=true

. "$here/../_shared/revision.sh"
cnx_parse_and_install "$@"
src="$CNX_SRC"
lib="$CNX_LIB_R"
sep=":"
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) sep=";" ;; esac
export R_LIBS="${lib}${R_LIBS:+${sep}${R_LIBS}}"
export CEREBRO_COMMIT="$CNX_SHA"
mkdir -p "$work" "$here/results"

{
  printf 'key\tvalue\n'
  printf 'ref\t%s\n' "$CNX_REF"
  printf 'sha\t%s\n' "$CNX_SHA"
  printf 'version\t%s\n' "$CNX_VERSION"
  printf 'dirty\t%s\n' "$CNX_DIRTY"
  printf 'recorded\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$here/results/manifest.tsv"

serve() {
  local log="$1"; shift
  "$@" >"$log" 2>&1 &
  local pid=$!
  pids+=("$pid")
  until grep -qE 'Listening on http' "$log"; do
    kill -0 "$pid" 2>/dev/null || { cat "$log" >&2; exit 1; }
    sleep 2
  done
}
url_of() { grep -oE 'http://127\.0\.0\.1:[0-9]+' "$1" | tail -n 1; }
builder_url_of() { grep -oE 'Open the Builder at http://[^ ]+' "$1" | tail -n 1 | sed 's/^Open the Builder at //'; }
pids=()
trap 'for p in "${pids[@]:-}"; do [ -n "$p" ] && { pkill -P "$p" 2>/dev/null; kill "$p" 2>/dev/null; } || true; done' EXIT

if [ "$step" = all ] || [ "$step" = capture ]; then
  Rscript "$src/run-demo.R" --data=1m,ren,allen --prepare-only
fi

Rscript "$here/scripts/prepare_inputs.R" "$CEREBRO_LARGE_CACHE" "$here/results/inputs"
too_big="$(find "$here/results/inputs" -type f -size +90M 2>/dev/null | head -n 1)"
if [ -n "$too_big" ]; then
  echo "$too_big is over 90 MB: thin the plot input (prepare_inputs.R) before it is committed." >&2
  exit 1
fi

if [ "$step" = all ] || [ "$step" = capture ]; then
  serve "$work/viewer.log" Rscript "$src/run-demo.R" --data=1m,ren,allen
  # Windows R needs C:/ paths: cygpath under Git Bash, the path as it is elsewhere
  shared_r="$(cygpath -m "$here/../_shared/revision.R" 2>/dev/null || echo "$here/../_shared/revision.R")"
  serve "$work/builder.log" Rscript -e \
    "source('$shared_r');assert_cerebronexus(); launchCerebroBuilder(port = 18772, launch_browser = FALSE)"
  Rscript "$here/scripts/capture_viewer.R" "$(url_of "$work/viewer.log")" "$here/results/captures"
  Rscript "$here/scripts/capture_builder.R" "$(builder_url_of "$work/builder.log")" "$here/results/captures"
fi

if [ "$step" = all ] || [ "$step" = figures ]; then
  Rscript "$here/scripts/figures.R" "$here/results/inputs" "$here/results/captures" "$here/figures"
  Rscript "$here/../_shared/check_figures.R" "$here/figures"
fi
