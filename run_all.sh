#!/usr/bin/env bash
# Run one, several or all topics on one CerebroNexus revision.
#
#   bash run_all.sh --ref <branch|tag|sha> --cerebro-repo DIR [--allow-dirty] [topic ...]
#
# --ref is resolved once to a commit, installed into its own library and used by every topic of the run. The data are
# in data/ of this repository (not committed): what a topic needs and is missing is downloaded or prepared first
# (topics/_shared/data.sh). Without topics, every topic of this system runs: Windows (Git Bash) runs
# viewer_performance builder_performance app_export tool_comparison; Linux or WSL runs builder_formats builder_validation
# interface_figures tcell_clone_tracking (and app_export, which runs on both).
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

case "$(uname -s)" in
  MINGW* | MSYS* | CYGWIN*) here_ok=(viewer_performance builder_performance app_export tool_comparison) system=Windows ;;
  *) here_ok=(builder_formats builder_validation interface_figures tcell_clone_tracking app_export) system=Linux ;;
esac

# shellcheck source=topics/_shared/revision.sh
. "$root/topics/_shared/revision.sh"
cnx_parse_and_install "$@"
topics=("${CNX_REST_ARGS[@]}")
[ "${#topics[@]}" -gt 0 ] || topics=("${here_ok[@]}")
for t in "${topics[@]}"; do
  [[ " ${here_ok[*]} " == *" $t "* ]] && continue
  case "$t" in
    viewer_performance | builder_performance | tool_comparison) echo "$t runs on Windows (Git Bash), not here" >&2 ;;
    builder_formats | builder_validation | interface_figures | tcell_clone_tracking) echo "$t runs on Linux or WSL, not here" >&2 ;;
    *) echo "Unknown topic: $t (expression_backends is frozen and runs on its own)" >&2 ;;
  esac
  exit 2
done

echo "============================================================"
echo "  $system: ${topics[*]}"
echo "  CerebroNexus $CNX_VERSION, commit $CNX_SHA (ref $CNX_REF)"
echo "============================================================"
# shellcheck source=topics/_shared/data.sh
. "$root/topics/_shared/data.sh"
cnx_fetch_data "${topics[@]}"
data="$CNX_DATA"

for t in "${topics[@]}"; do
  echo ">>> $t"
  case "$t" in
    viewer_performance)
      bash "$root/topics/viewer_performance/run.sh" run --ref "$CNX_SHA" --large-examples "$data"
      bash "$root/topics/viewer_performance/run.sh" spatial --ref "$CNX_SHA" --data "$data"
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
      ;;
    builder_formats)
      bash "$root/topics/builder_formats/run.sh" run --ref "$CNX_SHA" "$data/topic-inputs" "$root/topics/builder_formats/results"
      ;;
    builder_validation)
      export BV_DATA="$data/builder-validation"
      [ -f "$BV_DATA/inputs/visium_anterior1.rds" ] ||
        bash "$root/topics/builder_validation/run.sh" prepare --ref "$CNX_SHA"
      bash "$root/topics/builder_validation/run.sh" run --ref "$CNX_SHA"
      ;;
    interface_figures)
      CEREBRO_LARGE_CACHE="$data" bash "$root/topics/interface_figures/run.sh" all --ref "$CNX_SHA"
      ;;
    tcell_clone_tracking)
      TCELL_PREPARED="$data" bash "$root/topics/tcell_clone_tracking/run.sh" all --ref "$CNX_SHA"
      ;;
  esac
done
