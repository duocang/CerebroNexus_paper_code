#!/usr/bin/env bash
# Tool comparison: time and memory of five viewers on the same data (Windows, Git Bash). See README.md.
#
# Usage: bash topics/tool_comparison/run.sh <step> [arguments of the step]
#
#   run        measure (bench.py; every tool, 6 tiers takes hours; --tiers 5000 --reps 1 --genes 3 for a quick look)
#   figures    draw figures/ from the newest run in results/ (plot.R), then check them
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  run)
    py="$here/env/py/Scripts/python.exe"
    [ -x "$py" ] || py=python
    exec "$py" "$here/scripts/bench.py" "$@"
    ;;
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
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
