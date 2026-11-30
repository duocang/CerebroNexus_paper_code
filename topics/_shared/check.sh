# The check before a full run (run_all.sh --check): every step a run needs, in a few minutes, without downloading the
# data or measuring. Sourced after cnx_parse_and_install (the --ref revision is resolved and installed) and data.sh.
#
#   cnx_check topic ...
cnx_check() {
  local root="$cnx_data_repo" topics=" $* " bad=0 c sep=":" t0=$SECONDS
  case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) sep=";" ;; esac
  step() { printf '\n== %s\n' "$1"; }
  fail() {
    echo "  FAIL $1" >&2
    bad=1
  }
  gpu_ok() { # the line a GPU check prints, or what it says on failure (chromote's own warnings left out)
    local out err
    err="$(mktemp)"
    if out="$("$@" 2>"$err")"; then
      echo "  ok   $out"
    else
      fail "$(grep -v 'non-close frame' "$err" | tail -n 3)"
    fi
    rm -f "$err"
  }

  step "software"
  for c in Rscript git curl unzip pdfinfo pdffonts pdfimages; do
    command -v "$c" >/dev/null && echo "  ok   $c" || fail "$c is not installed"
  done
  Rscript -e 'if (getRversion() != "4.6.1") stop("R ", getRversion(), " is not R 4.6.1")' 2>/dev/null &&
    echo "  ok   R 4.6.1" || fail "R is not 4.6.1"
  if [[ "$topics" == *" tool_comparison "* || "$topics" == *" viewer_performance "* ]]; then
    for c in uv npm; do command -v "$c" >/dev/null && echo "  ok   $c" || fail "$c is not installed"; done
  fi
  c="$(cnx_chrome)" && echo "  ok   Google Chrome ($c)" || fail "Google Chrome is not installed"

  step "CerebroNexus $CNX_VERSION ($CNX_SHA)"
  local rroot="$root" # R on Windows reads C:/..., not /c/...
  command -v cygpath >/dev/null && rroot="$(cygpath -m "$root")"
  R_LIBS="$CNX_LIB_R${R_LIBS:+$sep$R_LIBS}" Rscript -e \
    "source('$rroot/topics/_shared/revision.R'); suppressMessages(library(CerebroNexus)); invisible(assert_cerebronexus())" &&
    echo "  ok   the installed library is this commit and version" || fail "the installed CerebroNexus is not $CNX_SHA"

  step "packages"
  (cd "$root" && Rscript install.R benchmark --check --ref "$CNX_SHA" --cerebro-repo "$CNX_REPO" >/dev/null 2>&1) &&
    echo "  ok   R packages of the benchmarks" || fail "R packages missing: bash setup_env.sh"
  if [[ "$topics" == *" tool_comparison "* || "$topics" == *" viewer_performance "* ]]; then
    local tc="$root/topics/tool_comparison" py
    py="$(cnx_tc_python)"
    if [ "$CNX_SYSTEM" != Windows ] && [ -d "$tc/env/py/Scripts" ]; then
      fail "topics/tool_comparison/env/ was set up by Windows; on $CNX_SYSTEM use a checkout of its own"
    elif [ -x "$py" ] &&
      uv pip install --dry-run --python "$py" -r "$tc/scripts/setup/requirements.txt" 2>&1 |
      grep -q "Would make no changes"; then
      echo "  ok   Python environment (requirements.txt)"
    else
      fail "Python environment differs from requirements.txt: bash setup_env.sh"
    fi
  fi
  if [[ "$topics" == *" tool_comparison "* ]]; then
    (cd "$root/topics/tool_comparison" && Rscript --vanilla scripts/setup/setup_r.R --check >/dev/null 2>&1) &&
      echo "  ok   R library of the other viewers (env/rlib)" || fail "env/rlib incomplete: bash setup_env.sh"
  fi

  step "download addresses"
  cnx_check_downloads "$@" || bad=1
  local demos
  demos="$(cnx_demos "$@")"
  [ -z "$demos" ] || echo "  (the demo data sets $demos are downloaded by CerebroNexus' run-demo.R)"

  if [[ "$topics" == *" tool_comparison "* || "$topics" == *" viewer_performance "* ]]; then
    step "GPU (the timings of what Chrome draws need a hardware GPU)"
    local py
    py="$(cnx_tc_python)"
    if [[ "$topics" == *" viewer_performance "* ]]; then
      gpu_ok Rscript "$root/topics/_shared/gpu_check.R"
      if [ -x "$py" ]; then
        gpu_ok "$py" "$root/topics/_shared/gpu_check.py" --headed
      fi
    fi
    if [[ "$topics" == *" tool_comparison "* ]] && [ -x "$py" ]; then
      gpu_ok "$py" "$root/topics/_shared/gpu_check.py"
    fi
  fi

  step "Viewer smoke test"
  local log
  log="$(mktemp)"
  if R_LIBS="$CNX_LIB_R${R_LIBS:+$sep$R_LIBS}" Rscript "$root/topics/_shared/smoke_viewer.R" >"$log" 2>&1; then
    echo "  ok   $(tail -n 1 "$log")"
  else
    sed 's/^/  /' "$log" >&2
    fail "the Viewer smoke test failed"
  fi
  rm -f "$log"

  step "unit tests and results check"
  (cd "$root" && Rscript -e 'r <- do.call(rbind, lapply(setdiff(Sys.glob("topics/*/tests"), "topics/expression_backends/tests"),
      function(d) as.data.frame(testthat::test_dir(d, reporter = "silent", stop_on_failure = FALSE))))
    cat(sprintf("  %d tests, %d failed, %d errors\n", nrow(r), sum(r$failed), sum(r$error)))
    quit(status = as.integer(sum(r$failed) + sum(r$error) > 0))' 2>/dev/null) || fail "unit tests"
  Rscript "$root/topics/_shared/check_results.R" >/dev/null 2>&1 && echo "  ok   results check" ||
    fail "results check: Rscript topics/_shared/check_results.R"

  printf '\n'
  if [ "$bad" = 0 ]; then
    echo "All checks passed in $((SECONDS - t0)) s: ready for bash run_all.sh --ref $CNX_REF --cerebro-repo $CNX_REPO ${*}"
  else
    echo "Some checks failed ($((SECONDS - t0)) s); see FAIL above." >&2
  fi
  return "$bad"
}
