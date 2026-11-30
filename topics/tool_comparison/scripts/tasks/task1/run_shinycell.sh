#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
CAP="${TC_CAP_DIR:?TC_CAP_DIR must be set}"
while read -r d r k w; do
  scripts/tasks/run_r.sh scripts/tasks/task1/shinycell.R "$d" "$r" "$k" "$w" "$CAP/task1/shinycell_${d}_${r}_${k}_w${w}.json" > "$CAP/evidence/task1/shinycell_${d}_${r}_${k}_w${w}.log" 2>&1
  tail -1 "$CAP/evidence/task1/shinycell_${d}_${r}_${k}_w${w}.log" | cut -c1-120
done <<'ROWS'
I1 sce orig 0
I1 sce rewritten 0
I1 sce rewritten 1
I1 seurat rewritten 0
I1 seurat rewritten 1
I2 seurat orig 0
I3 sce orig 0
I3 sce rewritten 0
I3 sce rewritten 1
I4 sce orig 0
I4 sce-dup constructed 0
I4 sce-dup constructed 1
ROWS
