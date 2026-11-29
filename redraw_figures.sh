#!/usr/bin/env bash
# Redraw the paper figures from the results committed under topics/*/results/ and check every figures folder
# against the Genome Biology rules (topics/_shared/check_figures.R). Needs neither the large data sets nor
# CerebroNexus; Rscript, pdfinfo, pdffonts and pdfimages must be on PATH.
#
#   bash redraw_figures.sh [topic ...]      # default: every topic that has figures
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$root"
all=(expression_backends tool_comparison viewer_performance builder_validation interface_figures tcell_clone_tracking)
topics=("$@")
[ "${#topics[@]}" -gt 0 ] || topics=("${all[@]}")

for t in "${topics[@]}"; do
  echo ">>> $t"
  case "$t" in
    expression_backends)
      bash topics/expression_backends/scripts/render-figures.sh
      Rscript topics/_shared/check_figures.R topics/expression_backends/figures
      ;;
    tool_comparison | viewer_performance | builder_validation) bash "topics/$t/run.sh" figures ;;
    interface_figures | tcell_clone_tracking) bash "topics/$t/run.sh" redraw ;;
    *)
      echo "No figures for topic: $t (known: ${all[*]})" >&2
      exit 2
      ;;
  esac
done
echo "All figures redrawn and checked: ${topics[*]}"
