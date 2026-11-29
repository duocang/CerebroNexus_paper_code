#!/usr/bin/env bash
# Run Rscript in the isolated comparison environment (native Windows, English locale).
# Requires CNX_LIB_R, CNX_EXPECTED_SHA, and CNX_EXPECTED_VERSION (exported by run.sh via _shared/revision.sh).
# Usage: scripts/tasks/run_r.sh <script.R> [args...]
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
if [ -z "${CNX_LIB_R:-}" ] || [ -z "${CNX_EXPECTED_SHA:-}" ]; then
  echo "ERROR: CNX_LIB_R / CNX_EXPECTED_SHA not set; invoke via 'bash topics/tool_comparison/run.sh <step> --ref <ref>'." >&2
  exit 2
fi
rlib_w="$(cygpath -w "$HERE/env/rlib" 2>/dev/null || echo "$HERE/env/rlib")"
cnx_w="$(cygpath -w "$CNX_LIB_R" 2>/dev/null || echo "$CNX_LIB_R")"
export LANGUAGE=en LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
export R_LIBS="${cnx_w};${rlib_w}"
export R_LIBS_USER="${cnx_w};${rlib_w}"
export R_LIBS_SITE=""
export R_PROFILE_USER="" R_ENVIRON_USER=""
exec "${TC_RSCRIPT:-/c/R/R-4.6.1/bin/Rscript.exe}" --vanilla "$@"
