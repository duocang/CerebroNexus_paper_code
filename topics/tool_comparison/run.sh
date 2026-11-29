#!/usr/bin/env bash
# Tool comparison: five viewers (CerebroNexus, ShinyCell, iSEE, cellxgene, Vitessce) on the same data (Windows, Git Bash).
#
# Usage: bash topics/tool_comparison/run.sh <step> --ref <branch|tag|sha> [arguments of the step]
#
#   run          timing: build, start, start again, colour by genes, memory -> results/timing/<run_dir>/
#   capability   Task 1 (capability) + Task 2 (selection accuracy) -> results/capability/<run_dir>/
#   deploy       Task 4 (build/deploy, login, state restore, killed update) -> results/deploy/<run_dir>/
#   panels       screenshot panels of the figure (scripts/report/capture_figures.py)
#   figures      draw figures/ (fig-tool-timing, fig-tool-capability, fig-tool-deploy) from results/*, then check
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
py="$here/env/py/Scripts/python.exe"
[ -x "$py" ] || py=python
export CNX_TC_DATA="${CNX_TC_DATA:-$(cd "$here/../../.." && pwd -P)/data/tool-comparison}"

case "$step" in
  run) "$py" "$here/scripts/bench.py" "$@" ;;
  capability)
    . "$here/../_shared/revision.sh"
    cnx_parse_and_install "$@"
    stamp="$(date +%Y%m%d-%H%M%S)"
    dirty_tag=""
    [ "$CNX_DIRTY" = "1" ] && dirty_tag="_dirty"
    run_id="${stamp}_${CNX_VERSION}_${CNX_S7}${dirty_tag}"
    export TC_CAP_DIR="$here/results/capability/$run_id"
    mkdir -p "$TC_CAP_DIR/task1" "$TC_CAP_DIR/task2" "$TC_CAP_DIR/evidence/task1" "$TC_CAP_DIR/evidence/task2"
    {
      printf 'key\tvalue\n'
      printf 'run_id\t%s\n' "$run_id"
      printf 'ref\t%s\n' "$CNX_REF"
      printf 'sha\t%s\n' "$CNX_SHA"
      printf 'version\t%s\n' "$CNX_VERSION"
      printf 'dirty\t%s\n' "$CNX_DIRTY"
      printf 'started\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    } > "$TC_CAP_DIR/manifest.tsv"
    cd "$here"
    bash scripts/tasks/task1/run_all.sh
    bash scripts/tasks/task2/run_all.sh
    "$py" scripts/report/aggregate_task1.py "$TC_CAP_DIR"
    "$py" scripts/report/aggregate_task2.py "$TC_CAP_DIR"
    ;;
  deploy)
    . "$here/../_shared/revision.sh"
    cnx_parse_and_install "$@"
    stamp="$(date +%Y%m%d-%H%M%S)"
    dirty_tag=""
    [ "$CNX_DIRTY" = "1" ] && dirty_tag="_dirty"
    run_id="${stamp}_${CNX_VERSION}_${CNX_S7}${dirty_tag}"
    export TC_DEPLOY_DIR="$here/results/deploy/$run_id"
    mkdir -p "$TC_DEPLOY_DIR"
    {
      printf 'key\tvalue\n'
      printf 'run_id\t%s\n' "$run_id"
      printf 'ref\t%s\n' "$CNX_REF"
      printf 'sha\t%s\n' "$CNX_SHA"
      printf 'version\t%s\n' "$CNX_VERSION"
      printf 'dirty\t%s\n' "$CNX_DIRTY"
      printf 'started\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    } > "$TC_DEPLOY_DIR/manifest.tsv"
    cd "$here"
    "${TC_RSCRIPT:-/c/R/R-4.6.1/bin/Rscript.exe}" --vanilla scripts/tasks/task4/t1_t2.R "${CNX_REST_ARGS[@]}"
    "${TC_RSCRIPT:-/c/R/R-4.6.1/bin/Rscript.exe}" --vanilla scripts/tasks/task4/t3.R "${CNX_REST_ARGS[@]}"
    ;;
  panels)
    . "$here/../_shared/revision.sh"
    cnx_parse_and_install "$@"
    cd "$here" && "$py" scripts/report/capture_figures.py "${CNX_REST_ARGS[@]}"
    ;;
  figures)
    "${TC_RSCRIPT:-Rscript}" "$here/scripts/plot.R" "$@"
    out="$here/figures"
    prev=""
    for a in "$@"; do
      [ "$prev" = "--out" ] && out="$a"
      prev="$a"
    done
    "${TC_RSCRIPT:-Rscript}" "$here/../_shared/check_figures.R" "$out"
    ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
