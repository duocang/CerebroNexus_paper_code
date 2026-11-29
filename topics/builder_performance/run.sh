#!/usr/bin/env bash
# Builder performance: edit, import, Build and export of the Builder (results/builder/),
# plus streaming H5 writer for large matrices (results/h5_writer/).
#
# Usage: bash topics/builder_performance/run.sh <step> [arguments of the step]
#
#   fixtures   make the fixtures (--out DIR)
#   run        measure Builder performance (--ref REF --fixtures DIR [--baseline REF])
#   compare    compare two runs in results/builder/
#   h5-writer  measure streaming H5 writer (--ref REF --baseline REF --source FILE)
#   test       unit tests of the harness
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  fixtures | run | compare) Rscript "$here/scripts/$step.R" "$@" ;;
  h5-writer) Rscript "$here/scripts/h5_writer/run.R" "$@" ;;
  test)
    tests="$(cygpath -m "$here/tests" 2>/dev/null || echo "$here/tests")"
    Rscript -e "testthat::test_dir(\"$tests\")"
    ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
