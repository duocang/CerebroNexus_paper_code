#!/usr/bin/env bash
# Viewer performance: page and action timings of CerebroNexus revisions side by side (Windows). See README.md.
#
# Usage: bash topics/viewer_performance/run.sh <step> [arguments of the step]
#
#   run        python perf.py --data <large-examples> [--versions REV ...]   (default: the pin; 5 rounds)
#   compare    verdicts of a run folder (perf.py does this at its end):  compare results/<run> [--baseline LABEL]
#   figures    draw figures/fig-viewer-performance (newest run, or the run folders given), then check it
#   test       unit test of compare.R
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  run) exec "${PYTHON:-python}" "$here/scripts/perf.py" "$@" ;; # PYTHON: a Python with playwright and psutil
  compare) exec Rscript "$here/scripts/compare.R" "$@" ;;
  figures)
    Rscript "$here/scripts/plot.R" "$@"
    out="$here/figures"
    prev=""
    for a in "$@"; do
      [ "$prev" = "--out" ] && out="$a"
      prev="$a"
    done
    exec Rscript "$here/../_shared/check_figures.R" "$out"
    ;;
  test) exec Rscript -e "testthat::test_dir(\"$here/tests\")" ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
