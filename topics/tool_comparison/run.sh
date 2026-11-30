#!/usr/bin/env bash
# Tool comparison: five viewers (CerebroNexus, ShinyCell, iSEE, cellxgene, Vitessce) on the same data.
#
# Usage: bash topics/tool_comparison/run.sh <step> --ref <branch|tag|sha> [arguments of the step]
#
#   run          timing: build, start, start again, colour by genes, memory -> results/timing/<run_dir>/
#   capability   Task 1 (capability) + Task 2 (selection accuracy) -> results/capability/<run_dir>/
#   deploy       Task 4 (build/deploy, login, state restore, killed update) -> results/deploy/<run_dir>/
#   panels       screenshot panels of the figure (scripts/report/capture_figures.py)
#   figures      draw figures/ (fig-tool-timing, fig-tool-capability, fig-tool-deploy) from results/*, then check
set -euo pipefail
# Contracts of the capability and deploy harnesses (topics/_shared/harness.tsv): a change to what they measure gives
# a new name. The timing harness names its own in scripts/bench.py.
cap_contract=tool-capability-v1
deploy_contract=tool-deploy-v1
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) py="$here/env/py/Scripts/python.exe" ;; *) py="$here/env/py/bin/python" ;; esac
[ -x "$py" ] || py=python
# the inputs (raw, inputs/, builds/): CNX_TC_DATA must be set for the run; no default
case "$step" in run | capability | deploy | panels)
  : "${CNX_TC_DATA:?Set CNX_TC_DATA to the tool-comparison data folder (raw/, inputs/, builds/)}" ;;
esac
export CNX_TC_DATA="${CNX_TC_DATA:-}"

case "$step" in
  run) # timings only with Chrome on a hardware GPU (topics/_shared/gpu_check.py), decided once for the run
    s="$("$py" "$here/../_shared/gpu_check.py" --print-setup)"
    read -r CNX_CHROME_MODE CNX_CHROME_WEBGPU <<<"$s"
    export CNX_CHROME_MODE CNX_CHROME_WEBGPU
    "$py" "$here/scripts/bench.py" "$@"
    ;;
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
      printf 'contract\t%s\n' "$cap_contract"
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
      printf 'contract\t%s\n' "$deploy_contract"
      printf 'ref\t%s\n' "$CNX_REF"
      printf 'sha\t%s\n' "$CNX_SHA"
      printf 'version\t%s\n' "$CNX_VERSION"
      printf 'dirty\t%s\n' "$CNX_DIRTY"
      printf 'started\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    } > "$TC_DEPLOY_DIR/manifest.tsv"
    cd "$here"
    "${TC_RSCRIPT:-Rscript}" --vanilla scripts/tasks/task4/t1_t2.R "${CNX_REST_ARGS[@]}"
    "${TC_RSCRIPT:-Rscript}" --vanilla scripts/tasks/task4/t3.R "${CNX_REST_ARGS[@]}"
    ;;
  panels)
    . "$here/../_shared/revision.sh"
    cnx_parse_and_install "$@"
    cd "$here" && "$py" scripts/report/capture_figures.py "${CNX_REST_ARGS[@]}"
    ;;
  figures)
    rs="${TC_RSCRIPT:-Rscript}"
    out="$here/figures"
    prev=""
    for a in "$@"; do
      [ "$prev" = "--out" ] && out="$a"
      prev="$a"
    done
    if [ "$#" -gt 0 ]; then
      "$rs" "$here/scripts/plot.R" "$@"
      "$rs" "$here/../_shared/check_figures.R" "$out"
      exit 0
    fi
    # Each figure only from results the rules allow (topics/_shared/check_results.R); a suite without any is
    # reported, and the step ends with status 3 once the others are drawn.
    missing=()
    drawn=0
    for s in capability timing deploy; do
      set +e
      "$rs" "$here/../_shared/check_results.R" --has "tool_comparison/$s"
      st=$?
      set -e
      case "$st" in
        0) "$rs" "$here/scripts/plot.R" --only "$s" && drawn=1 ;;
        3) missing+=("fig-tool-$s") ;;
        *) exit 1 ;;
      esac
    done
    [ "$drawn" = 0 ] || "$rs" "$here/../_shared/check_figures.R" "$out"
    if [ "${#missing[@]}" -gt 0 ]; then
      echo "MISSING (no results of the current contract, measure first): ${missing[*]}" >&2
      exit 3
    fi
    ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
