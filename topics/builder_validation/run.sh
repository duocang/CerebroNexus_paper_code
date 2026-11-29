#!/usr/bin/env bash
# Builder validation on real data, experiments A to F.
#
# Usage: bash topics/builder_validation/run.sh <step> [arguments of the step]
#
#   prepare    make the inputs (data/inputs/):  prepare --ref <ref>
#   run        run the experiments:             run --ref <ref> [A B C D E F]
#   figures    draw figures/ from the newest run in results/, then check them against the figure rules
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
step="${1:-help}"
[ "$#" -gt 0 ] && shift
case "$step" in
  prepare)
    . "$here/../_shared/revision.sh"
    cnx_parse_and_install "$@"
    cd "$here/../.."
    R_LIBS="$CNX_LIB_R${R_LIBS:+:$R_LIBS}" Rscript topics/builder_validation/scripts/00_prepare_inputs.R "${CNX_REST_ARGS[@]}"
    ;;
  run) bash "$here/scripts/run_ref.sh" "$@" ;;
  figures)
    cd "$here/../.."
    Rscript topics/builder_validation/scripts/figures.R "$@"
    Rscript topics/_shared/check_figures.R topics/builder_validation/figures
    ;;
  *)
    sed -n "2,/^set -euo/p" "${BASH_SOURCE[0]}" | sed "s/^# \{0,1\}//; \$d"
    [ "$step" = help ] || [ "$step" = -h ] || [ "$step" = --help ] || exit 2
    ;;
esac
