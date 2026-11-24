#!/usr/bin/env bash
# App export: time, memory and size of createShinyApp(), for one CerebroNexus revision. See README.md.
#
# Usage: bash topics/app_export/run.sh <step> [arguments of the step]
#
#   fixtures   make the CRB fixtures
#   run        measure (default revision: the pin)
#   compare    compare two runs in results/ (5 rounds by default; rank-sum verdicts)
#   test       unit test of compare.R
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  fixtures | run | compare) exec Rscript "$here/standard/$step.R" "$@" ;;
  test) exec Rscript -e "testthat::test_dir(\"$here/tests\")" ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
