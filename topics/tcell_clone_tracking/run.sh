#!/usr/bin/env bash
# Single-clone, single-patient tracking in the pan-cancer T-cell atlas
# (Zheng et al. 2021) with the CerebroNexus commit in ../cerebronexus.pin.
#
#   bash topics/tcell_clone_tracking/run.sh [all|install|link|build|select|capture|figures|redraw]
#
# Linux or WSL. TCELL_WORK (default ~/.cache/cerebronexus-tcell) holds the
# source snapshot of the pinned commit, the separate R library and the data
# cache this run uses.
#   link   TCELL_PREPARED names an existing large-demo cache folder (the one
#          that holds tcell/source and tcell/cerebro-v1); its files are
#          hard-linked into $TCELL_WORK/cache so nothing in it is changed.
#   redraw draws and checks the figure from the committed results/ (plot inputs, tables, captures): needs neither the
#          large data nor CerebroNexus
#   build  instead builds the data set from the Zenodo archives with the
#          pinned commit (`run-demo.R --data=tcell --prepare-only`; about
#          14 GB download, 30 GB disk, 2.5 h). Not part of `all`.
set -euo pipefail
case "${1:-}" in
  help | -h | --help)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    exit 0
    ;;
esac
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-all}"
work="${TCELL_WORK:-$HOME/.cache/cerebronexus-tcell}"
export CEREBRO_LARGE_CACHE="$work/cache"
export LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8 LANGUAGE=en
# The one CerebroNexus revision of every topic: topics/cerebronexus.pin.
. "$here/../_shared/pin.sh"
commit="$PIN_COMMIT"
repo="$PIN_REPO"
src="$work/src-${commit:0:12}"
lib="$work/lib-${commit:0:12}"
tcell="$CEREBRO_LARGE_CACHE/tcell"
prepared="$tcell/cerebro-v1"
mkdir -p "$work" "$here/results"
# Draw the figure from the committed results/ and check it against the figure rules.
draw_figures() {
  # Arial only, from ARIAL_DIR or a standard location (as
  # topics/expression_backends/scripts/render-figures.sh does).
  font_src=""
  for dir in "${ARIAL_DIR:-}" /mnt/c/Windows/Fonts /usr/share/fonts/truetype/msttcorefonts     /usr/share/fonts/msttcore-fonts /Library/Fonts /System/Library/Fonts/Supplemental; do
    if [ -n "$dir" ] && find "$dir" -maxdepth 1 -iname 'arial.ttf' 2>/dev/null | grep -q .; then
      font_src="$dir"; break
    fi
  done
  [ -n "$font_src" ] || { echo "Arial not found; set ARIAL_DIR" >&2; exit 1; }
  fonts="$work/fonts"
  mkdir -p "$fonts"
  find "$font_src" -maxdepth 1 -iname 'arial*.ttf' -exec cp -f {} "$fonts/" \;
  cat >"$fonts/fonts.conf" <<CONF
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig>
  <dir>$fonts</dir>
  <cachedir>$fonts/cache</cachedir>
</fontconfig>
CONF
  export FONTCONFIG_FILE="$fonts/fonts.conf"
  Rscript "$here/scripts/figures.R" "$here/results/inputs" "$here/results" "$here/results/captures" "$here/figures"
  # The rule check needs poppler (pdfinfo, pdffonts).
  if command -v pdffonts >/dev/null; then
    Rscript "$here/../_shared/check_figures.R" "$here/figures"
  else
    # Nix R with Nix poppler: Nix libraries do not load into a system R.
    nix-shell -p poppler-utils R --run "Rscript '$here/../_shared/check_figures.R' '$here/figures'"
  fi
  # Resolution of every raster in the PDF as placed (point clouds 300 ppi; the
  # screenshot's ppi must equal the one in qa/screenshot-qa.csv).
  if command -v pdfimages >/dev/null; then
    pdfimages -list "$here/figures/fig-tcell-clone-tracking.pdf" >"$here/figures/qa/pdfimages.txt"
  else
    nix-shell -p poppler-utils --run "pdfimages -list '$here/figures/fig-tcell-clone-tracking.pdf'" >"$here/figures/qa/pdfimages.txt"
  fi
}

is() { [ "$step" = "$1" ] || { [ "$step" = all ] && [ "$1" != build ]; }; }

# A source snapshot of the pinned commit (git archive, no checkout switching).
if [ ! -f "$src/DESCRIPTION" ]; then
  mirror="$work/mirror.git"
  [ -d "$mirror" ] || git init -q --bare "$mirror"
  git -C "$mirror" cat-file -e "$commit^{commit}" 2>/dev/null ||
    git -C "$mirror" fetch -q "$repo" "$commit"
  mkdir -p "$src"
  git -C "$mirror" archive "$commit" | tar -x -C "$src"
fi

if is install; then
  mkdir -p "$lib"
  R CMD INSTALL --no-test-load --library="$lib" "$src"
fi
export R_LIBS="$lib${R_LIBS:+:$R_LIBS}"

if is link; then
  : "${TCELL_PREPARED:?Set TCELL_PREPARED to a large-demo cache folder with tcell/ (or run the build step)}"
  mkdir -p "$tcell/source" "$prepared"
  for f in data.expression.tar.gz data.metaInfo.tar.gz data.tcr.tar.gz; do
    ln -f "$TCELL_PREPARED/tcell/source/$f" "$tcell/source/$f"
  done
  # The Viewer pack (*.viewer/) is not linked: the pinned commit writes its own.
  for f in "$TCELL_PREPARED"/tcell/cerebro-v1/*; do
    [ -f "$f" ] && ln -f "$f" "$prepared/"
  done
fi

if is build; then
  (cd "$src" && Rscript run-demo.R --data=tcell --prepare-only) 2>&1 | tee "$work/build.log"
fi

if is select; then
  # Size and MD5 of the inputs (the build script checks MD5 only right after a
  # download).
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
  # run-demo.R always asks for a browser; R_BROWSER=true makes that a no-op.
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
  # The plot inputs are committed with the results (so the figure can be redrawn without the large data): each file
  # has to stay under GitHub's 100 MB limit.
  too_big="$(find "$here/results/inputs" -type f -size +90M 2>/dev/null | head -n 1)"
  if [ -n "$too_big" ]; then
    echo "$too_big is over 90 MB: thin the plot input (prepare_inputs.R) before it is committed." >&2
    exit 1
  fi
  draw_figures
fi

if [ "$step" = redraw ]; then
  draw_figures
fi

if [ "$step" = all ]; then
  Rscript -e "testthat::test_dir('$here/tests', stop_on_failure = TRUE)"
  Rscript -e 'suppressPackageStartupMessages({library(CerebroNexus); library(chromote); library(ggplot2);
    library(patchwork); library(ggrastr); library(ragg); library(svglite); library(testthat)})
    message("CerebroNexus from ", find.package("CerebroNexus")); sessionInfo()'
fi
