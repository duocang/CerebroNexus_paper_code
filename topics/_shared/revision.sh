# Shared Bash wrapper around topics/_shared/revision.R for shell entry points (Git Bash on Windows, or Linux).
# Parses `--ref <ref>`, `--cerebro-repo <dir>`, `--allow-dirty` from arguments (or uses CNX_RESOLVED_SHA),
# installs CerebroNexus into the isolated <sha12> library, and exports:
#   CNX_REF, CNX_SHA, CNX_S12, CNX_S7, CNX_VERSION, CNX_REPO, CNX_DIRTY, CNX_SRC, CNX_LIB,
#   CNX_EXPECTED_SHA, CNX_EXPECTED_VERSION, CNX_RESOLVED_SHA, CNX_RESOLVED_REF
# Remaining non-revision CLI arguments are placed in `CNX_REST_ARGS` array.

cnx_parse_and_install() {
  local shared_dir
  shared_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
  local r_file="$shared_dir/revision.R"
  if command -v cygpath >/dev/null 2>&1; then
    r_file="$(cygpath -m "$r_file")"
  fi

  local ref="" repo="" cache="${CNX_CACHE:-}" allow_dirty=""
  CNX_REST_ARGS=()
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --ref)
        [ "$#" -ge 2 ] || { echo "ERROR: --ref requires an argument" >&2; return 2; }
        ref="$2"; shift 2 ;;
      --ref=*)
        ref="${1#--ref=}"; shift ;;
      --cerebro-repo)
        [ "$#" -ge 2 ] || { echo "ERROR: --cerebro-repo requires a directory" >&2; return 2; }
        repo="$2"; shift 2 ;;
      --cerebro-repo=*)
        repo="${1#--cerebro-repo=}"; shift ;;
      --allow-dirty)
        allow_dirty="--allow-dirty"; shift ;;
      *)
        CNX_REST_ARGS+=("$1"); shift ;;
    esac
  done

  local cmd_args=(install)
  [ -n "$ref" ] && cmd_args+=(--ref "$ref")
  [ -n "$repo" ] && cmd_args+=(--cerebro-repo "$repo")
  [ -n "$cache" ] && cmd_args+=(--cache "$cache")
  [ -n "$allow_dirty" ] && cmd_args+=("$allow_dirty")

  local rscript_bin="${TC_RSCRIPT:-Rscript}"
  local kv_out
  kv_out="$("$rscript_bin" --vanilla "$r_file" "${cmd_args[@]}")" || return $?

  while IFS='=' read -r k v; do
    v="${v%$'\r'}"
    case "$k" in
      ref) CNX_REF="$v" ;;
      sha) CNX_SHA="$v" ;;
      s12) CNX_S12="$v" ;;
      s7) CNX_S7="$v" ;;
      version) CNX_VERSION="$v" ;;
      repo) CNX_REPO="$v" ;;
      dirty) CNX_DIRTY="$v" ;;
      src) CNX_SRC="$v" ;;
      lib) CNX_LIB="$v" ;;
    esac
  done <<<"$kv_out"

  # Convert Windows C:/ paths to /mnt/c or /c when needed for bash file tests, while keeping R-friendly paths too
  CNX_LIB_R="$CNX_LIB"
  CNX_SRC_R="$CNX_SRC"
  if command -v cygpath >/dev/null 2>&1; then
    CNX_LIB="$(cygpath -u "$CNX_LIB")"
    CNX_SRC="$(cygpath -u "$CNX_SRC")"
  fi

  export CNX_REF CNX_SHA CNX_S12 CNX_S7 CNX_VERSION CNX_REPO CNX_DIRTY CNX_SRC CNX_LIB CNX_SRC_R CNX_LIB_R
  export CNX_EXPECTED_SHA="$CNX_SHA"
  export CNX_EXPECTED_VERSION="$CNX_VERSION"
  export CNX_RESOLVED_SHA="$CNX_SHA"
  export CNX_RESOLVED_REF="$CNX_REF"
  [ "$CNX_DIRTY" = "1" ] && export CNX_WORKTREE_DIRTY=1 || true
}
