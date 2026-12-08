# The topics and the data they need, in data/ of this repository (not committed). Sourced by run_all.sh and
# fetch_data.sh after cnx_parse_and_install (uses CNX_SRC, CNX_LIB_R, CNX_SHA, CNX_VERSION, CNX_REPO).
#
#   cnx_pick_topics topic ...   sets CNX_TOPICS: the topics named, or every topic; stops on an unknown one
#   cnx_fetch_data topic ...    downloads what is missing, prepares the demo data sets with the measured revision's
#                               run-demo.R (again when another revision wrote them) and makes fixtures and inputs (the app_export
#                               fixtures again for another commit)
#   cnx_check_downloads topic ... every download address answers (nothing is downloaded)

cnx_data_repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
CNX_DATA="$cnx_data_repo/data"
CNX_ALL_TOPICS="viewer_performance builder_performance app_export tool_comparison builder_formats builder_validation
  interface_figures tcell_clone_tracking"
case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) CNX_SYSTEM=Windows ;; *) CNX_SYSTEM="$(uname -s)" ;; esac

cnx_pick_topics() {
  local t
  CNX_TOPICS=("$@")
  [ "${#CNX_TOPICS[@]}" -gt 0 ] || read -r -a CNX_TOPICS <<<"$(echo $CNX_ALL_TOPICS)"
  for t in "${CNX_TOPICS[@]}"; do
    [[ " $(echo $CNX_ALL_TOPICS) " == *" $t "* ]] && continue
    echo "Unknown topic: $t (expression_backends is frozen and runs on its own)" >&2
    return 2
  done
}

# the Python of tool_comparison's environment (env/py): Scripts/python.exe on Windows, bin/python elsewhere (by the
# system, not by what runs: WSL can run a Windows python.exe, which then misreads the /mnt/c paths)
cnx_tc_python() {
  local d="$cnx_data_repo/topics/tool_comparison/env/py"
  if [ "$CNX_SYSTEM" = Windows ]; then echo "$d/Scripts/python.exe"; else echo "$d/bin/python"; fi
}

# the files the topics download: topics, path below data/, address
cnx_downloads() {
  cat <<'EOF'
builder_formats	topic-inputs/visium_spatialdata_0.7.1.zip	https://scverse-exampledata.s3.eu-west-1.amazonaws.com/spatialdata/spatialdata-sandbox/visium_spatialdata_0.7.1.zip
builder_formats	topic-inputs/minipbcite.h5mu	https://github.com/gtca/h5xx-datasets/raw/main/datasets/minipbcite.h5mu
builder_validation,tool_comparison	topic-inputs/pbmc3k.h5ad	https://raw.githubusercontent.com/chanzuckerberg/cellxgene/main/example-dataset/pbmc3k.h5ad
builder_validation	topic-inputs/Xenium_V1_FF_Mouse_Brain_Coronal_Subset_CTX_HP_outs.zip	https://cf.10xgenomics.com/samples/xenium/1.0.2/Xenium_V1_FF_Mouse_Brain_Coronal_Subset_CTX_HP/Xenium_V1_FF_Mouse_Brain_Coronal_Subset_CTX_HP_outs.zip
tool_comparison	topic-inputs/visium_hne_adata.h5ad	https://ndownloader.figshare.com/files/26098397
tool_comparison	1m/source/1M_neurons_filtered_gene_bc_matrices_h5.h5	https://cf.10xgenomics.com/samples/cell-exp/1.3.0/1M_neurons/1M_neurons_filtered_gene_bc_matrices_h5.h5
EOF
}

# the demo data sets of the topics (run-demo.R --data=...)
cnx_demos() {
  local topics=" $* " d=""
  [[ "$topics" == *" viewer_performance "* ]] && d="$d,1m,ren,cosmx,allen,eae"
  [[ "$topics" == *" app_export "* ]] && d="$d,1m,cosmx"
  [[ "$topics" == *" interface_figures "* ]] && d="$d,1m,ren,allen"
  [[ "$topics" == *" tcell_clone_tracking "* ]] && d="$d,tcell"
  echo "$d" | tr ',' '\n' | sed '/^$/d' | sort -u | paste -sd, -
}

# Google Chrome, where Playwright (channel="chrome") and chromote look for it; prints the path
cnx_chrome() {
  local c
  for c in "${CHROMOTE_CHROME:-}" "/c/Program Files/Google/Chrome/Application/chrome.exe" \
    "/c/Program Files (x86)/Google/Chrome/Application/chrome.exe" \
    "${LOCALAPPDATA:+$(cygpath -u "$LOCALAPPDATA" 2>/dev/null)/Google/Chrome/Application/chrome.exe}" \
    /opt/google/chrome/chrome "$(command -v google-chrome-stable 2>/dev/null)" \
    "$(command -v google-chrome 2>/dev/null)"; do
    [ -n "$c" ] && [ -f "$c" ] && echo "$c" && return 0
  done
  return 1
}

cnx_uses() { # topics-of-a-download-line topic ...
  local users=",$1," t
  shift
  for t in "$@"; do [[ "$users" == *",$t,"* ]] && return 0; done
  return 1
}

cnx_check_downloads() {
  local users path url bad=0
  while IFS=$'\t' read -r users path url; do
    cnx_uses "$users" "$@" || continue
    if curl -sfL --max-time 30 -r 0-0 -o /dev/null "$url"; then # the first byte only (some hosts refuse HEAD)
      echo "  ok   $path"
    else
      echo "  FAIL $path: $url does not answer" >&2
      bad=1
    fi
  done < <(cnx_downloads)
  return "$bad"
}

cnx_fetch_data() {
  local topics=" $* " sep=":" demos m users path url
  mkdir -p "$CNX_DATA"
  case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) sep=";" ;; esac
  has() { [[ "$topics" == *" $1 "* ]]; }
  echo "Data: $CNX_DATA"

  while IFS=$'\t' read -r users path url; do
    cnx_uses "$users" "$@" || continue
    [ -f "$CNX_DATA/$path" ] && continue
    echo "  downloading $path"
    mkdir -p "$(dirname "$CNX_DATA/$path")"
    curl -fL --retry 3 --progress-bar -o "$CNX_DATA/$path.part" "$url" &&
      mv "$CNX_DATA/$path.part" "$CNX_DATA/$path" || return 1
  done < <(cnx_downloads)

  demos="$(cnx_demos "$@")"
  if [ -n "$demos" ]; then
    echo "  preparing $demos with CerebroNexus $CNX_VERSION"
    (cd "$CNX_SRC" && CEREBRO_LARGE_CACHE="$CNX_DATA" R_LIBS="$CNX_LIB_R${R_LIBS:+$sep$R_LIBS}" \
      Rscript run-demo.R --data="$demos" --prepare-only) || return 1
  fi

  if { has builder_performance || has app_export; } && [ ! -f "$CNX_DATA/builder-perf/MD5SUMS" ]; then
    Rscript "$cnx_data_repo/topics/builder_performance/scripts/fixtures.R" --out "$CNX_DATA/builder-perf" || return 1
  fi
  if has app_export && [ "$(cat "$CNX_DATA/app-export/COMMIT" 2>/dev/null)" != "$CNX_SHA" ]; then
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
