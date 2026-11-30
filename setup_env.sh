#!/usr/bin/env bash
# Install what the topics need on this machine, once (again after a change of the package lists):
#
#   bash setup_env.sh --ref <branch|tag|sha> --cerebro-repo DIR
#
# - the R packages of the benchmarks (install.R benchmark; CerebroNexus' own imports read from --ref);
# - on Windows, for tool_comparison and the spatial suite of viewer_performance: the Python environment
#   topics/tool_comparison/env/py (uv, Python 3.11, the versions of scripts/setup/requirements.txt) and the R library of
#   the other viewers topics/tool_comparison/env/rlib (scripts/setup/setup_r.R).
# Needs: R 4.6.1 (with Rtools on Windows), Git, curl, unzip; on Windows also uv, Node.js with npm and Google Chrome.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=topics/_shared/data.sh
. "$root/topics/_shared/data.sh" # cnx_chrome
missing=()
for c in Rscript git curl unzip; do command -v "$c" >/dev/null || missing+=("$c"); done

Rscript "$root/install.R" benchmark "$@"

case "$(uname -s)" in
  MINGW* | MSYS* | CYGWIN*)
    for c in uv npm; do command -v "$c" >/dev/null || missing+=("$c"); done
    cnx_chrome >/dev/null || missing+=("Google Chrome")
    if [ "${#missing[@]}" -gt 0 ]; then
      echo "Install first: ${missing[*]}" >&2
      exit 1
    fi
    tc="$root/topics/tool_comparison"
    [ -x "$tc/env/py/Scripts/python.exe" ] || uv venv --python 3.11 "$tc/env/py"
    uv pip install --python "$tc/env/py/Scripts/python.exe" -r "$tc/scripts/setup/requirements.txt"
    mkdir -p "$tc/env/rlib"
    (cd "$tc" && Rscript --vanilla scripts/setup/setup_r.R)
    ;;
  *)
    if [ "${#missing[@]}" -gt 0 ]; then
      echo "Install first: ${missing[*]}" >&2
      exit 1
    fi
    ;;
esac
echo "Environment ready. Next: bash run_all.sh --ref <ref> --cerebro-repo DIR"
