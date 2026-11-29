#!/usr/bin/env bash
# Run experiments A-F on an explicit CerebroNexus revision (--ref <branch|tag|sha>),
# writing unsuffixed CSVs and captures into results/<YYYYMMDD-HHMMSS>_<version>_<sha7>/.
#
# Usage:
#   bash topics/builder_validation/scripts/run_ref.sh --ref <ref> [--cerebro-repo DIR] [--allow-dirty] [A B C D E F]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
here="$PWD"

. "$here/../_shared/revision.sh"
cnx_parse_and_install "$@"

if [ -z "${TMPDIR:-}" ]; then
  if [ "$(printf '%s' "$PWD/data/tmp/" | wc -c)" -le 60 ]; then TMPDIR="$PWD/data/tmp/"; else TMPDIR=/tmp/bv_tmp; fi
fi
export TMPDIR
mkdir -p "$TMPDIR"

stamp="$(date +%Y%m%d-%H%M%S)"
dirty_tag=""
[ "$CNX_DIRTY" = "1" ] && dirty_tag="_dirty"
run_id="${stamp}_${CNX_VERSION}_${CNX_S7}${dirty_tag}"
export BV_RESULTS_DIR="$here/results/$run_id"
mkdir -p "$BV_RESULTS_DIR/logs"

sep=":"
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) sep=";" ;; esac
export R_LIBS="${CNX_LIB_R}${R_LIBS:+${sep}${R_LIBS}}"

{
  printf 'key\tvalue\n'
  printf 'run_id\t%s\n' "$run_id"
  printf 'ref\t%s\n' "$CNX_REF"
  printf 'sha\t%s\n' "$CNX_SHA"
  printf 'version\t%s\n' "$CNX_VERSION"
  printf 'dirty\t%s\n' "$CNX_DIRTY"
  printf 'started\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$BV_RESULTS_DIR/manifest.tsv"

WANT=("${CNX_REST_ARGS[@]}")
[ "${#WANT[@]}" -eq 0 ] && WANT=(A B C D E F)
want() {
  local x
  for x in "${WANT[@]}"; do [ "$x" = "$1" ] && return 0; done
  return 1
}
run() {
  local name="$1"; shift
  "$@" > "$BV_RESULTS_DIR/logs/${name}.log" 2>&1 || { echo "$name FAILED (see $BV_RESULTS_DIR/logs/${name}.log)"; return 1; }
  echo "$name ok"
}

echo "Running builder_validation -> $BV_RESULTS_DIR"
run environment Rscript scripts/environment.R
want A && run A_malformed_inputs Rscript scripts/A_malformed_inputs.R
want B && run B_end_to_end Rscript scripts/B_end_to_end.R
want C && run C_publish_faults Rscript scripts/C_publish_faults.R
if want D; then
  run D_spatial_transforms_synthetic env D_OUT="D_spatial_transforms.csv" Rscript scripts/D_spatial_transforms.R synthetic
  run D_visium_crop env D_OUT="D_visium_crop.csv" Rscript scripts/D_spatial_transforms.R crop
  run D_multisection env D_OUT="D_multisection.csv" Rscript scripts/D_spatial_transforms.R multisection
fi
want E && run E_security Rscript scripts/E_security.R
if want F; then
  run F_selection Rscript scripts/F_selection.R
  run F_hdf5_end_to_end env B_BACKEND=h5 Rscript scripts/B_end_to_end.R
  run F_hdf5 Rscript scripts/F_hdf5.R
  run F_publish_faults_h5 env C_BACKEND=h5 C_DATA="C_h5_${CNX_S12}" Rscript scripts/C_publish_faults.R
fi
