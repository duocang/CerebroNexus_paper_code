#!/usr/bin/env bash
# Install what the topics need on this machine, once (again after a change of the package lists):
#
#   bash setup_env.sh --ref <branch|tag|sha> --cerebro-repo DIR
#
# - the R packages of the benchmarks (install.R benchmark; CerebroNexus' own imports read from --ref);
# - for tool_comparison and the spatial suite of viewer_performance: the Python environment
#   topics/tool_comparison/env/py (uv, Python 3.11, the versions of scripts/setup/requirements.txt) and the R library of
#   the other viewers topics/tool_comparison/env/rlib (scripts/setup/setup_r.R).
# Needs: R 4.6.1 (with Rtools on Windows), Git, curl, unzip, uv, Node.js with npm and Google Chrome. Runs in Git Bash on
# Windows or in bash on Linux.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=topics/_shared/data.sh
. "$root/topics/_shared/data.sh" # cnx_chrome, cnx_tc_python
missing=()
for c in Rscript git curl unzip uv npm; do command -v "$c" >/dev/null || missing+=("$c"); done
cnx_chrome >/dev/null || missing+=("Google Chrome")
if [ "${#missing[@]}" -gt 0 ]; then
  echo "Install first: ${missing[*]}" >&2
  exit 1
fi

Rscript "$root/install.R" benchmark "$@"

tc="$root/topics/tool_comparison"
# env/ holds environments of one system (Windows: Scripts/, Lib/, DLLs; Linux: bin/, lib/, .so): a checkout shared
# by two systems (WSL on a Windows folder) cannot use them; each system needs a checkout of its own.
if { [ "$CNX_SYSTEM" = Windows ] && [ -d "$tc/env/py/bin" ]; } ||
  { [ "$CNX_SYSTEM" != Windows ] && [ -d "$tc/env/py/Scripts" ]; }; then
  echo "topics/tool_comparison/env/ was set up by another system; clone this repository on $CNX_SYSTEM itself" >&2
  exit 1
fi
[ -x "$(cnx_tc_python)" ] || uv venv --python 3.11 "$tc/env/py"
uv pip install --python "$(cnx_tc_python)" -r "$tc/scripts/setup/requirements.txt"
mkdir -p "$tc/env/rlib"
(cd "$tc" && Rscript --vanilla scripts/setup/setup_r.R)
echo "Environment ready. Next: bash run_all.sh --ref <ref> --cerebro-repo DIR --check"
