#!/usr/bin/env bash
# Make the tool-comparison inputs below CNX_TC_DATA (raw/, inputs/) from the files data.sh downloaded into the data
# folder DIR. A step whose output is there is skipped. Called by topics/_shared/data.sh.
#
#   CNX_TC_DATA=DIR/tool-comparison bash topics/tool_comparison/scripts/setup/make_inputs.sh DIR
set -euo pipefail
dir="${1:?usage: make_inputs.sh DATA_DIR}"
tc="${CNX_TC_DATA:?Set CNX_TC_DATA}"
topic="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
s="$topic/scripts/setup"
case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) py="$topic/env/py/Scripts/python.exe" ;; *) py="$topic/env/py/bin/python" ;; esac
[ -x "$py" ] || { echo "ERROR: no Python environment in $topic/env/py (see the topic README)" >&2; exit 1; }
mkdir -p "$tc/raw" "$tc/inputs"
link() { [ -e "$2" ] || ln "$1" "$2" 2>/dev/null || cp "$1" "$2"; }

link "$dir/topic-inputs/pbmc3k.h5ad" "$tc/raw/pbmc3k.h5ad"
link "$dir/topic-inputs/visium_hne_adata.h5ad" "$tc/raw/visium_hne_adata.h5ad"
link "$dir/1m/source/1M_neurons_filtered_gene_bc_matrices_h5.h5" "$tc/raw/1M_neurons_filtered_gene_bc_matrices_h5.h5"

in="$tc/inputs"
[ -f "$in/e18_500000.h5ad" ] || "$py" "$s/prep_inputs.py" # the 10k, 100k, 500k tiers and default_genes.txt
"$py" "$s/subset_tiers.py" 5000 20000 50000            # skips a tier that is there
[ -f "$in/e18_1300000.h5ad" ] || "$py" "$s/prep_inputs_full.py"
[ -f "$in/I2_seurat.rds" ] || bash "$topic/scripts/tasks/run_r.sh" "$s/make_i2.R"
[ -f "$in/I2.h5ad" ] || "$py" "$s/make_i2_i4.py"
[ -f "$in/I1_rewritten.h5ad" ] || "$py" "$s/rewrite_h5ad.py" "$tc/raw/pbmc3k.h5ad" "$in/I1_rewritten.h5ad"
[ -f "$in/I3_rewritten.h5ad" ] || "$py" "$s/rewrite_h5ad.py" "$tc/raw/visium_hne_adata.h5ad" "$in/I3_rewritten.h5ad"
[ -f "$in/sweep_genes.txt" ] || cp "$s/sweep_genes.txt" "$in/" # the 20 genes drawn once (PROTOCOL_round3.md)
[ -f "$in/vitessce-js/entry.js" ] || bash "$s/vitessce/build.sh" "$in/vitessce-js"
echo "tool-comparison inputs ready: $tc"
