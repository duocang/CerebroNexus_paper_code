#!/usr/bin/env bash
# Viewer performance: how fast every page and action of the Viewer responds, and how much memory it uses, for one
# CerebroNexus revision or several side by side (Windows). Two suites: `pages` (results/pages/) and `spatial`
# (results/spatial/).
#
# Usage: bash topics/viewer_performance/run.sh <step> [arguments of the step]
#
#   run        the pages suite (scripts/pages/run.R --ref REF --large-examples DIR [--baseline REF])
#   spatial    the spatial suite (scripts/spatial/perf.py --ref REF --data DIR [--versions REV ...])
#   compare    two runs of the pages suite: compare RUN_A RUN_B   (spatial: compare-spatial results/spatial/<run>)
#   figures    draw figures/fig-viewer-pages and figures/fig-viewer-spatial* from the newest runs, then check them
#   gpu        the GPU tier of the pages suite (scripts/pages/gpu/run.R --ref REF --baseline REF)
#   test       the unit tests of both suites
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
rscript="${CNX_RSCRIPT:-$(command -v Rscript 2>/dev/null || echo /c/R/R-4.6.1/bin/Rscript.exe)}"
case "$step" in
  run) "$rscript" "$here/scripts/pages/run.R" "$@" ;;
  spatial) "${PYTHON:-python}" "$here/scripts/spatial/perf.py" "$@" ;;
  compare) "$rscript" "$here/scripts/pages/compare.R" "$@" ;;
  compare-spatial) "$rscript" "$here/scripts/spatial/compare.R" "$@" ;;
  gpu) "$rscript" "$here/scripts/pages/gpu/run.R" "$@" ;;
  figures)
    "$rscript" "$here/scripts/pages/plot.R" --out "$here/figures/fig-viewer-pages.pdf"
    "$rscript" "$here/scripts/spatial/plot.R" --out "$here/figures"
    "$rscript" "$here/../_shared/check_figures.R" "$here/figures"
    ;;
  test)
    tests="$(cygpath -m "$here/tests" 2>/dev/null || echo "$here/tests")"
    "$rscript" -e "testthat::test_dir(\"$tests\")"
    ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
