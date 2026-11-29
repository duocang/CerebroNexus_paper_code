#!/usr/bin/env bash
# Top-level batch orchestrator: resolves `--ref <branch|tag|sha>` ONCE at the start into a 40-char commit SHA,
# checks worktree cleanliness, installs CerebroNexus into the isolated <sha12> library, and exports CNX_RESOLVED_SHA
# so every topic in the batch measures the exact same commit even if the branch moves mid-run.
#
# Usage:
#   bash run_all.sh --ref <branch|tag|sha> [--cerebro-repo DIR] [--large-examples DIR] [--allow-dirty] [topic ...]
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
large_examples="${CNX_LARGE_EXAMPLES:-$root/../data/large-examples-857}"

args=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --large-examples)
      large_examples="$2"; shift 2 ;;
    --large-examples=*)
      large_examples="${1#--large-examples=}"; shift ;;
    *)
      args+=("$1"); shift ;;
  esac
done

# shellcheck source=topics/_shared/revision.sh
. "$root/topics/_shared/revision.sh"
cnx_parse_and_install "${args[@]}"
export CNX_LARGE_EXAMPLES="$large_examples"

echo "============================================================"
echo "Batch CerebroNexus revision locked for this run:"
echo "  ref     : $CNX_REF"
echo "  commit  : $CNX_SHA"
echo "  version : $CNX_VERSION"
echo "  dirty   : $CNX_DIRTY"
echo "  library : $CNX_LIB_R"
echo "  data    : $CNX_LARGE_EXAMPLES"
echo "============================================================"

topics=("${CNX_REST_ARGS[@]}")
if [ "${#topics[@]}" -eq 0 ]; then
  echo "No topics listed; specify one or more topics after --ref <ref> (e.g. app_export builder_performance viewer_performance tool_comparison)."
  exit 0
fi

for t in "${topics[@]}"; do
  echo ">>> Running topic: $t (commit $CNX_S12)"
  case "$t" in
    viewer_performance)
      bash "$root/topics/viewer_performance/run.sh" run --ref "$CNX_SHA" --large-examples "$CNX_LARGE_EXAMPLES"
      bash "$root/topics/viewer_performance/run.sh" spatial --ref "$CNX_SHA" --data "$CNX_LARGE_EXAMPLES"
      ;;
    builder_performance)
      bash "$root/topics/builder_performance/run.sh" run --ref "$CNX_SHA" --fixtures "$CNX_LARGE_EXAMPLES/builder-perf"
      ;;
    app_export)
      bash "$root/topics/app_export/run.sh" run --ref "$CNX_SHA" --large-examples "$CNX_LARGE_EXAMPLES" --fixtures "$CNX_LARGE_EXAMPLES/app-export"
      ;;
    tool_comparison)
      bash "$root/topics/tool_comparison/run.sh" run --ref "$CNX_SHA"
      bash "$root/topics/tool_comparison/run.sh" capability --ref "$CNX_SHA"
      bash "$root/topics/tool_comparison/run.sh" deploy --ref "$CNX_SHA"
      ;;
    builder)
      bash "$root/topics/builder/run.sh" run --ref "$CNX_SHA" "$CNX_LARGE_EXAMPLES/topic-inputs" "$root/topics/builder/results"
      ;;
    builder_validation)
      bash "$root/topics/builder_validation/run.sh" run --ref "$CNX_SHA"
      ;;
    interface_figures)
      CEREBRO_LARGE_CACHE="$CNX_LARGE_EXAMPLES" bash "$root/topics/interface_figures/run.sh" all --ref "$CNX_SHA"
      ;;
    tcell_clone_tracking)
      TCELL_PREPARED="$CNX_LARGE_EXAMPLES" bash "$root/topics/tcell_clone_tracking/run.sh" all --ref "$CNX_SHA"
      ;;
    *)
      echo "Unknown or frozen topic: $t" >&2
      exit 2
      ;;
  esac
done
