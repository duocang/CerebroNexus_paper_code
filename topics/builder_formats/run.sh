#!/usr/bin/env bash
# Builder builds from a SpatialData zip and a CITE-seq MuData file.
#
# Usage: bash topics/builder_formats/run.sh run --ref <branch|tag|sha> [--cerebro-repo DIR] <inputs_folder> <output_folder>
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  run) Rscript --vanilla "$here/scripts/build_crbs.R" "$@" ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
