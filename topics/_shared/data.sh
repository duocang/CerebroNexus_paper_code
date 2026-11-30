# Put the data the listed topics need into data/ of this repository (not committed). Sourced by run_all.sh after
# cnx_parse_and_install (uses CNX_SRC, CNX_LIB_R, CNX_SHA, CNX_VERSION, CNX_REPO).
#
#   cnx_fetch_data topic ...
#
# What is there is kept, what is missing is made: files are downloaded; the demo data sets are prepared by the measured
# revision's run-demo.R (it prepares a set again when another revision wrote it); fixtures and the tool-comparison
# inputs are made by this repository's scripts.

cnx_data_repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
CNX_DATA="$cnx_data_repo/data"

cnx_get() { # path below data/, URL
  [ -f "$CNX_DATA/$1" ] && return 0
  echo "  downloading $1"
  mkdir -p "$(dirname "$CNX_DATA/$1")"
  curl -fL --retry 3 --progress-bar -o "$CNX_DATA/$1.part" "$2" && mv "$CNX_DATA/$1.part" "$CNX_DATA/$1"
}

cnx_fetch_data() {
  local topics=" $* " sep=":" demos="" m
  mkdir -p "$CNX_DATA"
  case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) sep=";" ;; esac
  has() { [[ "$topics" == *" $1 "* ]]; }
  echo "Data: $CNX_DATA"

  # downloads
  if has builder_formats; then
    cnx_get topic-inputs/visium_spatialdata_0.7.1.zip https://s3.embl.de/spatialdata/spatialdata-sandbox/visium_spatialdata_0.7.1.zip
    cnx_get topic-inputs/minipbcite.h5mu https://github.com/gtca/h5xx-datasets/raw/main/datasets/minipbcite.h5mu
  fi
  if has builder_validation || has tool_comparison; then
    cnx_get topic-inputs/pbmc3k.h5ad https://raw.githubusercontent.com/chanzuckerberg/cellxgene/main/example-dataset/pbmc3k.h5ad
  fi
  if has builder_validation; then
    cnx_get topic-inputs/Xenium_V1_FF_Mouse_Brain_Coronal_Subset_CTX_HP_outs.zip \
      https://cf.10xgenomics.com/samples/xenium/1.0.2/Xenium_V1_FF_Mouse_Brain_Coronal_Subset_CTX_HP/Xenium_V1_FF_Mouse_Brain_Coronal_Subset_CTX_HP_outs.zip
  fi
  if has tool_comparison; then
    cnx_get topic-inputs/visium_hne_adata.h5ad https://ndownloader.figshare.com/files/26098397
    cnx_get 1m/source/1M_neurons_filtered_gene_bc_matrices_h5.h5 \
      https://cf.10xgenomics.com/samples/cell-exp/1.3.0/1M_neurons/1M_neurons_filtered_gene_bc_matrices_h5.h5
  fi

  # demo data sets, prepared by the measured revision (its run-demo.R also downloads their sources)
  has viewer_performance && demos="$demos,1m,ren,cosmx,allen,eae"
  has app_export && demos="$demos,1m,cosmx"
  has interface_figures && demos="$demos,1m,ren"
  has tcell_clone_tracking && demos="$demos,tcell"
  demos="$(echo "$demos" | tr ',' '\n' | sed '/^$/d' | sort -u | paste -sd, -)"
  if [ -n "$demos" ]; then
    echo "  preparing $demos with CerebroNexus $CNX_VERSION"
    (cd "$CNX_SRC" && CEREBRO_LARGE_CACHE="$CNX_DATA" R_LIBS="$CNX_LIB_R${R_LIBS:+$sep$R_LIBS}" \
      Rscript run-demo.R --data="$demos" --prepare-only) || return 1
  fi

  # fixtures and inputs made here
  if { has builder_performance || has app_export; } && [ ! -f "$CNX_DATA/builder-perf/MD5SUMS" ]; then
    Rscript "$cnx_data_repo/topics/builder_performance/scripts/fixtures.R" --out "$CNX_DATA/builder-perf" || return 1
  fi
  if has app_export && [ "$(cat "$CNX_DATA/app-export/VERSION" 2>/dev/null)" != "$CNX_VERSION" ]; then
    Rscript "$cnx_data_repo/topics/app_export/scripts/fixtures.R" --from "$CNX_DATA/builder-perf" \
      --out "$CNX_DATA/app-export" --ref "$CNX_SHA" --cerebro-repo "$CNX_REPO" || return 1
  fi
  if has builder_validation; then
    mkdir -p "$CNX_DATA/builder-validation/raw/xenium/brain"
    cp -n "$CNX_DATA/topic-inputs/pbmc3k.h5ad" "$CNX_DATA/builder-validation/raw/"
    for m in cell_feature_matrix.h5 cells.csv.gz experiment.xenium morphology_mip.ome.tif; do
      [ -f "$CNX_DATA/builder-validation/raw/xenium/brain/$m" ] ||
        unzip -q -o -j "$CNX_DATA/topic-inputs/Xenium_V1_FF_Mouse_Brain_Coronal_Subset_CTX_HP_outs.zip" "$m" \
          -d "$CNX_DATA/builder-validation/raw/xenium/brain" || return 1
    done
  fi
  if has tool_comparison; then
    CNX_TC_DATA="$CNX_DATA/tool-comparison" bash "$cnx_data_repo/topics/tool_comparison/scripts/setup/make_inputs.sh" \
      "$CNX_DATA" || return 1
  fi
  echo "Data ready"
}
