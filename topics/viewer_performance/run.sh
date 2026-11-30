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
#   figures    draw figures/fig-viewer-pages and figures/fig-viewer-spatial* from the current result sets, then check
#              them (status 3: a suite has no results of its current contract yet)
#   gpu        the GPU tier of the pages suite (scripts/pages/gpu/run.R --ref REF --baseline REF)
#   test       the unit tests of both suites
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
rscript="${CNX_RSCRIPT:-$(command -v Rscript)}" || { echo "Rscript is not on PATH; set CNX_RSCRIPT" >&2; exit 2; }
case "$step" in
  run) "$rscript" "$here/scripts/pages/run.R" "$@" ;; # Chrome on a hardware GPU or no run (_shared/gpu.R)
  spatial)
    # the Python environment setup_env.sh makes (playwright, psutil), unless PYTHON names another
    case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) py="$here/../tool_comparison/env/py/Scripts/python.exe" ;;
      *) py="$here/../tool_comparison/env/py/bin/python" ;;
    esac
    py="${PYTHON:-$py}"
    [ -x "$py" ] || py=python
    "$py" "$here/../_shared/gpu_check.py" --headed # only on a hardware GPU
    "$py" "$here/scripts/spatial/perf.py" "$@"
    ;;
  compare) "$rscript" "$here/scripts/pages/compare.R" "$@" ;;
  compare-spatial) "$rscript" "$here/scripts/spatial/compare.R" "$@" ;;
  gpu) "$rscript" "$here/scripts/pages/gpu/run.R" "$@" ;;
  figures)
    # Each figure only from results the rules allow (topics/_shared/check_results.R); a suite without any is
    # reported, and the step ends with status 3 once the others are drawn.
    missing=()
    drawn=0
    for s in pages spatial; do
      set +e
      "$rscript" "$here/../_shared/check_results.R" --has "viewer_performance/$s"
      st=$?
      set -e
      case "$s:$st" in
        pages:0) "$rscript" "$here/scripts/pages/plot.R" --out "$here/figures/fig-viewer-pages.pdf" && drawn=1 ;;
        spatial:0) "$rscript" "$here/scripts/spatial/plot.R" --out "$here/figures" && drawn=1 ;;
        pages:3) missing+=(fig-viewer-pages) ;;
        spatial:3) missing+=(fig-viewer-spatial fig-viewer-spatial-scaling fig-viewer-spatial-memory) ;;
        *) exit 1 ;;
      esac
    done
    [ "$drawn" = 0 ] || "$rscript" "$here/../_shared/check_figures.R" "$here/figures"
    if [ "${#missing[@]}" -gt 0 ]; then
      echo "MISSING (no results of the current contract, measure first): ${missing[*]}" >&2
      exit 3
    fi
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
