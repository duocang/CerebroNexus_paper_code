#!/usr/bin/env bash
# Tool comparison: five viewers (CerebroNexus, ShinyCell, iSEE, cellxgene, Vitessce) on the same data (Windows, Git Bash).
# Four suites, see README.md: timing, capability and selection, deploy and recovery, screenshot panels.
#
# Usage: bash topics/tool_comparison/run.sh <step> [arguments of the step]
#
#   run          timing: build, start, start again, colour by genes, memory (scripts/bench.py; every tool and 7 tiers
#                takes hours; --tiers 5000 --reps 1 --genes 3 for a quick look)
#   capability   what each tool imports and shows (Task 1) and how well its selections hit a truth set (Task 2):
#                scripts/tasks/task1/run_all.sh, scripts/tasks/task2/run_all.sh, then the summaries
#   deploy       build and deploy time, login, state restore and killed updates (Task 4): scripts/tasks/task4
#   panels       the screenshot panels of the figure (scripts/report/capture_figures.py)
#   figures      draw figures/ from the newest timing run (plot.R) and from the tables of the capability and deploy
#                suites (plot_round2.R; --results DIR, default the round-2 tables in archive/round2/results), then check
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
py="$here/env/py/Scripts/python.exe"
[ -x "$py" ] || py=python
case "$step" in
  run) "$py" "$here/scripts/bench.py" "$@" ;;
  capability)
    cd "$here"
    bash scripts/tasks/task1/run_all.sh
    bash scripts/tasks/task2/run_all.sh
    "$py" scripts/report/aggregate_task1.py
    "$py" scripts/report/aggregate_task2.py
    ;;
  deploy)
    cd "$here"
    Rscript scripts/tasks/task4/t1_t2.R "$@"
    Rscript scripts/tasks/task4/t3.R "$@"
    ;;
  panels) cd "$here" && "$py" scripts/report/capture_figures.py "$@" ;;
  figures)
    Rscript "$here/scripts/plot.R" "$@"
    Rscript "$here/scripts/plot_round2.R" "$@"
    out="$here/figures"
    prev=""
    for a in "$@"; do
      [ "$prev" = "--out" ] && out="$a"
      prev="$a"
    done
    Rscript "$here/../_shared/check_figures.R" "$out"
    ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
