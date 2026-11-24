#!/usr/bin/env bash
# Viewer performance: page and action timings of CerebroNexus revisions side by side (Windows). See README.md.
#
# Usage: bash topics/viewer_performance/run.sh <step> [arguments of the step]
#
#   run        python perf.py --data <large-examples> [--versions REV ...]   (default: the pin)
#   figures    plot.R: draw a figure from a results/*.csv
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  run) exec python "$here/perf.py" "$@" ;;
  figures) exec Rscript "$here/plot.R" "$@" ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
