#!/usr/bin/env bash
# Run one, several or all topics on one CerebroNexus revision.
#
#   bash run_all.sh --ref <branch|tag|sha> --cerebro-repo DIR [--check] [--allow-dirty] [topic ...]
#
# --ref is resolved once to a commit, installed into its own library and used by every topic of the run. The data are
# in data/ of this repository (not committed): what a topic needs and is missing is downloaded or prepared first
# (topics/_shared/data.sh; fetch_data.sh does only that). Without topics, every topic runs. Git Bash on Windows or
# bash on Linux.
#
# After a topic is measured its figures are drawn from the new results (run.sh figures, or redraw in its own all step).
#
# --check runs nothing and downloads nothing: it checks in a few minutes that the software, the packages, this revision,
# the download addresses, a Viewer in Chrome, the unit tests and the results check are all fine (topics/_shared/check.sh).
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=topics/_shared/data.sh
. "$root/topics/_shared/data.sh"
# shellcheck source=topics/_shared/check.sh
. "$root/topics/_shared/check.sh"

check=0 args=() named=() skip=0
for a in "$@"; do
  if [ "$a" = --check ]; then check=1; continue; fi
  args+=("$a")
  if [ "$skip" = 1 ]; then skip=0; continue; fi
  case "$a" in --ref | --cerebro-repo) skip=1 ;; --*) ;; *) named+=("$a") ;; esac
done
cnx_pick_topics "${named[@]}" || exit 2 # before the install: a wrong topic name stops at once
topics=("${CNX_TOPICS[@]}")

# shellcheck source=topics/_shared/revision.sh
. "$root/topics/_shared/revision.sh"
cnx_parse_and_install "${args[@]}"
export CEREBRONEXUS_REPO="$CNX_REPO" # every topic takes the checkout from here (its own --cerebro-repo is not passed)
echo "============================================================"
echo "  $CNX_SYSTEM: ${topics[*]}"
echo "  CerebroNexus $CNX_VERSION, commit $CNX_SHA (ref $CNX_REF)"
echo "============================================================"
if [ "$check" = 1 ]; then
  cnx_check "${topics[@]}"
  exit $?
fi
cnx_fetch_data "${topics[@]}"
data="$CNX_DATA"

for t in "${topics[@]}"; do
  echo ">>> $t"
  case "$t" in
    viewer_performance)
      bash "$root/topics/viewer_performance/run.sh" run --ref "$CNX_SHA" --large-examples "$data"
      bash "$root/topics/viewer_performance/run.sh" spatial --ref "$CNX_SHA" --data "$data"
      bash "$root/topics/viewer_performance/run.sh" figures
      ;;
    builder_performance)
      bash "$root/topics/builder_performance/run.sh" run --ref "$CNX_SHA" --fixtures "$data/builder-perf"
      ;;
    app_export)
      bash "$root/topics/app_export/run.sh" run --ref "$CNX_SHA" --large-examples "$data" --fixtures "$data/app-export"
      ;;
    tool_comparison)
      export CNX_TC_DATA="$data/tool-comparison"
      bash "$root/topics/tool_comparison/run.sh" run --ref "$CNX_SHA"
      bash "$root/topics/tool_comparison/run.sh" capability --ref "$CNX_SHA"
      bash "$root/topics/tool_comparison/run.sh" deploy --ref "$CNX_SHA"
      bash "$root/topics/tool_comparison/run.sh" figures
      ;;
    builder_formats)
      bash "$root/topics/builder_formats/run.sh" run --ref "$CNX_SHA" "$data/topic-inputs" "$root/topics/builder_formats/results"
      ;;
    builder_validation)
      export BV_DATA="$data/builder-validation"
      [ -f "$BV_DATA/inputs/visium_anterior1.rds" ] ||
        bash "$root/topics/builder_validation/run.sh" prepare --ref "$CNX_SHA"
      bash "$root/topics/builder_validation/run.sh" run --ref "$CNX_SHA"
      bash "$root/topics/builder_validation/run.sh" figures
      ;;
    interface_figures)
      CEREBRO_LARGE_CACHE="$data" bash "$root/topics/interface_figures/run.sh" all --ref "$CNX_SHA"
      ;;
    tcell_clone_tracking)
      TCELL_PREPARED="$data" bash "$root/topics/tcell_clone_tracking/run.sh" all --ref "$CNX_SHA"
      ;;
  esac
done
