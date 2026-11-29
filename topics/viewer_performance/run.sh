#!/usr/bin/env bash
# Viewer performance: how fast every page and action of the Viewer responds, and how much memory it uses, for one
# CerebroNexus revision or several side by side (Windows). Two suites: `pages` (every page and its in-page actions,
# cold and warm, memory) and `spatial` (the multi-section Spatial grid: Linked views, grid, Enlarge). See README.md.
#
# Usage: bash topics/viewer_performance/run.sh <step> [arguments of the step]
#
#   run        the pages suite on the pin (scripts/pages/run.R --large-examples DIR [--candidate REF] [--baseline REF])
#   spatial    the spatial suite (scripts/spatial/perf.py --data DIR [--versions REV ...]); PYTHON: a Python with
#              playwright and psutil
#   compare    two runs of the pages suite:  compare RUN_A RUN_B   (spatial: compare-spatial results/<run>)
#   figures    draw figures/fig-viewer-pages and figures/fig-viewer-spatial from the newest runs, then check them
#   gpu        the GPU tier of the pages suite (scripts/pages/gpu/run.R)
#   test       the unit tests of both suites
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  run) Rscript "$here/scripts/pages/run.R" "$@" ;;
  spatial) "${PYTHON:-python}" "$here/scripts/spatial/perf.py" "$@" ;;
  compare) Rscript "$here/scripts/pages/compare.R" "$@" ;;
  compare-spatial) Rscript "$here/scripts/spatial/compare.R" "$@" ;;
  gpu) Rscript "$here/scripts/pages/gpu/run.R" "$@" ;;
  figures)
    # the newest pages run (a run folder has pages.tsv) and the newest spatial run (raw.tsv, and no plan.tsv,
    # which every pages run writes first, finished or not); newest by time, as the folder names do not sort
    pages_run="$(ls -td "$here"/results/*/ 2>/dev/null | while read -r d; do [ -f "$d/pages.tsv" ] && echo "$d"; done | head -n 1)" || true
    [ -z "$pages_run" ] || Rscript "$here/scripts/pages/plot.R" "$pages_run" --out "$here/figures/fig-viewer-pages.pdf"
    spatial_run="$(ls -td "$here"/results/*/ 2>/dev/null | while read -r d; do [ -f "$d/raw.tsv" ] && [ ! -f "$d/plan.tsv" ] && echo "$d"; done | head -n 1)" || true
    [ -z "$spatial_run" ] || Rscript "$here/scripts/spatial/plot.R" "$spatial_run"
    Rscript "$here/../_shared/check_figures.R" "$here/figures"
    ;;
  test) # Windows R needs C:/ paths: cygpath under Git Bash, the path as it is elsewhere
    tests="$(cygpath -m "$here/tests" 2>/dev/null || echo "$here/tests")"
    Rscript -e "testthat::test_dir(\"$tests\")"
    ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
