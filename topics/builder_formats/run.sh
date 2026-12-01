#!/usr/bin/env bash
# Builder builds from a SpatialData zip and a CITE-seq MuData file.
#
# Usage: bash topics/builder_formats/run.sh run --ref <branch|tag|sha> [--cerebro-repo DIR] <inputs_folder> <output_folder>
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  run) # the whole console output of the run goes to <output_folder>/build.log as well
    out="${!#}"
    mkdir -p "$out"
    Rscript --vanilla "$here/scripts/build_crbs.R" "$@" 2>&1 | tee "$out/build.log"
    ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
