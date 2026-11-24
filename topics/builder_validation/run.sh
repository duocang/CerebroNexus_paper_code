#!/usr/bin/env bash
# Builder validation on real data, experiments A to F. See README.md.
#
# Usage: bash topics/builder_validation/run.sh <step> [arguments of the step]
#
#   prepare    make the inputs (data/inputs/)
#   run        run the experiments on the pin:  run [A B C D E F]
#   figures    draw figures/ from results/, then check them against the figure rules
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  prepare) cd "$here/../.." && exec Rscript topics/builder_validation/scripts/00_prepare_inputs.R "$@" ;;
  run) exec sh "$here/scripts/run_pin.sh" "$@" ;;
  figures)
    cd "$here/../.."
    Rscript topics/builder_validation/scripts/figures.R "$@"
    exec Rscript topics/_shared/check_figures.R topics/builder_validation/figures
    ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
