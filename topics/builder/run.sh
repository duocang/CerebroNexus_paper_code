#!/usr/bin/env bash
# Builder builds from a SpatialData zip and a CITE-seq MuData file. See README.md.
#
# Usage: bash topics/builder/run.sh <step> [arguments of the step]
#
#   install    install the pinned CerebroNexus into a library:  install <CerebroNexus checkout> <library>
#   run        build the CRBs:  run <library> <folder with the two inputs> <output folder>
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  install) exec Rscript --vanilla "$here/scripts/install_pin.R" "$@" ;;
  run) exec Rscript --vanilla "$here/scripts/build_crbs.R" "$@" ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
