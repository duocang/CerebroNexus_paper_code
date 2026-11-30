#!/usr/bin/env bash
# Task 1 for all five tools (PROTOCOL 6), writing into $TC_CAP_DIR.
set -euo pipefail
cd "$(dirname "$0")/../../.."
case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) PY=env/py/Scripts/python.exe ;; *) PY=env/py/bin/python ;; esac
CAP="${TC_CAP_DIR:?TC_CAP_DIR must be set (invoke via run.sh capability --ref <ref>)}"
DATA="${CNX_TC_DATA:?Set CNX_TC_DATA to the tool-comparison data folder}"
mkdir -p "$CAP/task1" "$CAP/evidence/task1" "$DATA/builds/t1"

echo "== CerebroNexus"
while read -r d r; do
  scripts/tasks/run_r.sh scripts/tasks/task1/cerebronexus.R "$d" "$r" "$CAP/task1/cerebronexus_${d}_${r}.json" > "$CAP/evidence/task1/cerebronexus_${d}_${r}.log" 2>&1
  tail -1 "$CAP/evidence/task1/cerebronexus_${d}_${r}.log" | cut -c1-140
done <<'ROWS'
I1 h5ad
I1 h5ad-nogroups
I2 h5ad
I2 seurat
I3 h5ad
I4 h5ad
ROWS
echo "== ShinyCell"; bash scripts/tasks/task1/run_shinycell.sh
echo "== iSEE"; bash scripts/tasks/task1/run_isee.sh
echo "== cellxgene"; "$PY" scripts/tasks/task1/t1_cellxgene.py "$CAP/task1" 2>&1 | tail -4 | cut -c1-200
echo "== Vitessce"; "$PY" scripts/tasks/task1/t1_vitessce.py "$CAP/task1" 2>&1 | tail -4 | cut -c1-200
echo "== UI checks"
while read -r t d r k w; do
  if [ "$t" = shinycell ]; then
    rm -rf "$DATA/builds/t1/ui_${t}_${d}_${r}_${k}_w${w}"
    cp -r "$DATA/builds/t1/sc_${d}_${r}_${k}_w${w}" "$DATA/builds/t1/ui_${t}_${d}_${r}_${k}_w${w}"
  fi
  "$PY" scripts/tasks/task1/ui_check.py "$t" "$d" "$r" "$k" "$w" "$CAP/task1/ui_${t}_${d}_${r}_${k}_w${w}.json" 2>&1 | tail -1 | cut -c1-200
done <<'ROWS'
isee I1 sce rewritten 0
isee I1 sce rewritten 1
isee I2 sce orig 0
isee I3 sce rewritten 0
isee I3 sce rewritten 1
isee I4 sce-dup constructed 0
shinycell I1 sce rewritten 1
shinycell I1 seurat rewritten 1
shinycell I2 seurat orig 0
shinycell I3 sce rewritten 1
shinycell I4 sce-dup constructed 1
ROWS
echo "TASK1 DONE"
