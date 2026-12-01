#!/usr/bin/env bash
# Single-clone, single-patient tracking in the pan-cancer T-cell atlas (Zheng et al. 2021).
#
#   bash topics/tcell_clone_tracking/run.sh <all|link|build|select|capture|figures> --ref <branch|tag|sha> [--cerebro-repo DIR] [--allow-dirty]
#   bash topics/tcell_clone_tracking/run.sh redraw     # draw and check from committed results/ (needs neither large data nor --ref)
set -euo pipefail
case "${1:-}" in
  help | -h | --help | "")
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ -z "${1:-}" ] && exit 2 || exit 0
    ;;
esac
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="$1"; shift
work="${TCELL_WORK:-$HOME/.cache/cerebronexus-tcell}"
export CEREBRO_LARGE_CACHE="$work/cache"
export LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8 LANGUAGE=en
mkdir -p "$work" "$here/results"

draw_figures() {
  Rscript "$here/scripts/figures.R" "$here/results/inputs" "$here/results" "$here/results/captures" "$here/figures"
  Rscript "$here/../_shared/check_figures.R" "$here/figures"
  if command -v pdfimages >/dev/null; then
    pdfimages -list "$here/figures/fig-tcell-clone-tracking.pdf" >"$here/figures/qa/pdfimages.txt"
  fi
}

if [ "$step" = redraw ]; then
  draw_figures
  exit 0
fi

. "$here/../_shared/revision.sh"
cnx_parse_and_install "$@"
src="$CNX_SRC"
lib="$CNX_LIB_R"
sep=":"
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) sep=";" ;; esac
export R_LIBS="${lib}${R_LIBS:+${sep}${R_LIBS}}"

tcell="$CEREBRO_LARGE_CACHE/tcell"
prepared="$tcell/prepared"

{
  printf 'key\tvalue\n'
  printf 'ref\t%s\n' "$CNX_REF"
  printf 'sha\t%s\n' "$CNX_SHA"
  printf 'version\t%s\n' "$CNX_VERSION"
  printf 'dirty\t%s\n' "$CNX_DIRTY"
  printf 'recorded\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$here/results/manifest.tsv"

is() { [ "$step" = "$1" ] || { [ "$step" = all ] && [ "$1" != build ]; }; }

if is link; then
  export TCELL_PREPARED="${TCELL_PREPARED:-${CNX_LARGE_EXAMPLES:-}}"
  : "${TCELL_PREPARED:?Set TCELL_PREPARED (or CNX_LARGE_EXAMPLES) to the data folder (data/ of this repository)}"
  mkdir -p "$tcell/source" "$prepared"
  for f in data.expression.tar.gz data.metaInfo.tar.gz data.tcr.tar.gz; do
    ln -f "$TCELL_PREPARED/tcell/source/$f" "$tcell/source/$f"
  done
  for f in "$TCELL_PREPARED"/tcell/prepared/*; do
    [ -f "$f" ] && ln -f "$f" "$prepared/"
  done
fi

if is build; then
  (cd "$src" && Rscript run-demo.R --data=tcell --prepare-only) 2>&1 | tee "$work/build.log"
fi

if is select; then
  (cd "$tcell/source" && for f in data.*.tar.gz; do
    printf '%s\t%s\t%s\n' "$f" "$(stat -c %s "$f")" "$(md5sum "$f" | cut -d' ' -f1)"
  done) >"$here/results/source-files.tsv"
  raw="$work/raw"
  mkdir -p "$raw"
  tar -xzf "$tcell/source/data.metaInfo.tar.gz" -C "$raw" \
    data/metaInfo/panC.freq.all.meta.tb.rds data/metaInfo/CD8_Tex.dpt_pseudotime.txt.gz
  tar -xzf "$tcell/source/data.tcr.tar.gz" -C "$raw" data/tcr/byCell/tcr.zhangLab.comb.flt.rds
  Rscript "$here/scripts/select_clones.R" "$raw/data" "$here/results"
fi

if is capture; then
  log="$work/viewer.log"
  (cd "$src" && R_BROWSER=true Rscript run-demo.R --data=tcell) >"$log" 2>&1 &
  pid=$!
  trap '{ pkill -P "$pid"; kill "$pid"; } 2>/dev/null || true' EXIT
  until grep -qE 'Listening on http' "$log"; do
    kill -0 "$pid" 2>/dev/null || { cat "$log" >&2; exit 1; }
    sleep 2
  done
  url="$(grep -oE 'http://127\.0\.0\.1:[0-9]+' "$log" | tail -n 1)"
  Rscript "$here/scripts/capture_viewer.R" "$url" "$here/results/captures" "$here/results"
fi

if is figures; then
  Rscript "$here/scripts/prepare_inputs.R" "$prepared" "$here/results" "$here/results/inputs"
  too_big="$(find "$here/results/inputs" -type f -size +90M 2>/dev/null | head -n 1)"
  if [ -n "$too_big" ]; then
    echo "$too_big is over 90 MB: thin the plot input (prepare_inputs.R) before it is committed." >&2
    exit 1
  fi
  draw_figures
fi

if [ "$step" = all ]; then
  # Windows R needs C:/ paths: cygpath under Git Bash, the path as it is elsewhere
  tests="$(cygpath -m "$here/tests" 2>/dev/null || echo "$here/tests")"
  Rscript -e "testthat::test_dir('$tests', stop_on_failure = TRUE)"
fi
