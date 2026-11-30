#!/usr/bin/env bash
# Task 2 for all five tools (PROTOCOL 7): three runs per route, writing into $TC_CAP_DIR.
set -euo pipefail
cd "$(dirname "$0")/../../.."
case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) PY=env/py/Scripts/python.exe ;; *) PY=env/py/bin/python ;; esac
CAP="${TC_CAP_DIR:?TC_CAP_DIR must be set (invoke via run.sh capability --ref <ref>)}"
mkdir -p "$CAP/task2" "$CAP/evidence/task2"
for s in S1 S2; do
  for r in region region-box attribute; do echo "== CerebroNexus $s $r"; "$PY" scripts/tasks/task2/t2_cerebronexus.py "$s" 3 "$r" 2>&1 | tail -3 | cut -c1-220; done
  for r in region attribute; do echo "== cellxgene $s $r"; "$PY" scripts/tasks/task2/t2_cellxgene.py "$s" "$r" 3 2>&1 | tail -3 | cut -c1-220; done
  for r in region region-box attribute; do echo "== iSEE $s $r"; "$PY" scripts/tasks/task2/t2_isee.py "$s" "$r" 3 2>&1 | tail -3 | cut -c1-220; done
  for r in region attribute; do echo "== Vitessce $s $r"; "$PY" scripts/tasks/task2/t2_vitessce.py "$s" "$r" 3 2>&1 | tail -3 | cut -c1-220; done
done
echo "== ShinyCell"; "$PY" scripts/tasks/task2/t2_shinycell.py 2>&1 | tail -3 | cut -c1-220
echo "TASK2 DONE"
