#!/usr/bin/env bash
# Builder performance: edit, import, Build and export of the Builder. See README.md.
#
# Usage: bash topics/builder_performance/run.sh <step> [arguments of the step]
#
#   fixtures   make the fixtures
#   run        measure (default revision: the pin)
#   compare    compare two runs in results/
#   test       unit tests of the harness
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
