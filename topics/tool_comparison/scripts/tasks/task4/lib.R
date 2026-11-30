## Shared helpers of the Task 4 driver (native Windows + cross-platform):
## paths, timed tool processes, servers, hermetic exported-app check, and
## headless Chrome verification via chromote.

`%||%` <- function(a, b) if (is.null(a)) b else a
t4_here <- local({
  file <- sub(
    "^--file=",
    "",
    grep("^--file=", commandArgs(FALSE), value = TRUE)
  )
  normalizePath(
    if (length(file)) file.path(dirname(file[[1L]]), "..", "..", "..") else ".",
    winslash = "/",
    mustWork = TRUE
  )
})
t4_scripts <- file.path(t4_here, "scripts", "tasks", "task4")
t4_bv <- normalizePath(
  file.path(t4_here, "..", "builder_validation"),
  winslash = "/",
  mustWork = TRUE
)
source(file.path(t4_here, "..", "_shared", "revision.R"))

## Resolve / install requested CerebroNexus revision if not already exported by run.sh
t4_cnx <- local({
  sha <- Sys.getenv("CNX_EXPECTED_SHA", "")
  lib <- Sys.getenv("CNX_LIB_R", Sys.getenv("CNX_LIB", ""))
  ver <- Sys.getenv("CNX_EXPECTED_VERSION", "")
  if (nzchar(sha) && nzchar(lib) && dir.exists(lib)) {
    list(
      sha = sha,
      version = ver,
      lib = normalizePath(lib, winslash = "/", mustWork = TRUE)
    )
  } else {
    ca <- commandArgs(trailingOnly = TRUE)
    ref_i <- match("--ref", ca)
    ref <- if (!is.na(ref_i) && ref_i < length(ca)) ca[[ref_i + 1L]] else NULL
    install_cerebronexus(
      ref = ref,
      extra_libs = file.path(t4_here, "env", "rlib")
    )
  }
})

t4_results <- normalizePath(
  Sys.getenv(
    "TC_DEPLOY_DIR",
    file.path(
      t4_here,
      "results",
      "deploy",
      format_run_id(t4_cnx$version, t4_cnx$sha)
    )
  ),
  winslash = "/",
  mustWork = FALSE
)
dir.create(t4_results, recursive = TRUE, showWarnings = FALSE)

t4_data <- normalizePath(
  Sys.getenv(
    "CNX_TC_DATA",
    file.path(t4_here, "..", "..", "..", "data", "tool-comparison")
  ),
  winslash = "/",
  mustWork = TRUE
)
on_win <- .Platform$OS.type == "windows"
t4_rscript <- Sys.getenv(
  "TC_RSCRIPT",
  file.path(R.home("bin"), if (on_win) "Rscript.exe" else "Rscript")
)
t4_py <- normalizePath(
  if (on_win) {
    file.path(t4_here, "env", "py", "Scripts", "python.exe")
  } else {
    file.path(t4_here, "env", "py", "bin", "python")
  },
  winslash = "/",
  mustWork = TRUE
)
t4_cellxgene <- normalizePath(
  if (on_win) {
    file.path(t4_here, "env", "py", "Scripts", "cellxgene.exe")
  } else {
    file.path(t4_here, "env", "py", "bin", "cellxgene")
  },
  winslash = "/",
  mustWork = TRUE
)
t4_glib <- normalizePath(
  file.path(t4_here, "env", "rlib"),
  winslash = "/",
  mustWork = TRUE
)
t4_cnlib <- paste(c(t4_cnx$lib, t4_glib), collapse = .Platform$path.sep)
t4_js <- normalizePath(
  file.path(t4_data, "inputs", "vitessce-js"),
  winslash = "/",
  mustWork = TRUE
)

## Use the rewritten pbmc3k h5ad (2,638 cells) so both R (anndataR) and Python tools read the identical input.
t4_input <- normalizePath(
  file.path(t4_data, "inputs", "I1_rewritten.h5ad"),
  winslash = "/",
  mustWork = TRUE
)
t4_input2 <- normalizePath(
  file.path(t4_data, "inputs", "pbmc3k_minus100.h5ad"),
  winslash = "/",
  mustWork = FALSE
)
if (!file.exists(t4_input2)) {
  rc <- processx::run(
    t4_py,
    c(file.path(t4_scripts, "pytools.py"), "minus100", t4_input, t4_input2)
  )
  if (rc$status != 0L) {
    stop("Failed to create pbmc3k_minus100.h5ad: ", rc$stderr)
  }
}
t4_runs <- normalizePath(
  file.path(t4_data, "builds", "t4_work"),
  winslash = "/",
  mustWork = FALSE
)
dir.create(t4_runs, recursive = TRUE, showWarnings = FALSE)

bv_one_line <- function(x, max = 300L) {
  x <- gsub("\\s+", " ", paste(x, collapse = " | "))
  if (nchar(x) > max) paste0(substr(x, 1, max), "...") else x
}
options(chromote.timeout = 60)
source(file.path(t4_bv, "scripts", "browser.R"))
t4_tools <- c("cerebronexus", "shinycell", "isee", "cellxgene", "vitessce")

t4_env <- function(extra = character()) {
  e <- Sys.getenv()
  e <- stats::setNames(as.character(e), names(e))
  e[["LANGUAGE"]] <- "en"
  e[["PYTHONIOENCODING"]] <- "utf-8"
  e[["PYTHONUTF8"]] <- "1"
  e[["R_PROFILE_USER"]] <- ""
  e[["R_ENVIRON_USER"]] <- ""
  e[names(extra)] <- extra
  e
}

t4_cnx_env <- function() {
  c(
    R_LIBS = t4_cnlib,
    R_LIBS_USER = t4_cnlib,
    CNX_LIB_R = t4_cnx$lib,
    CNX_EXPECTED_SHA = t4_cnx$sha,
    CNX_EXPECTED_VERSION = t4_cnx$version
  )
}

## Run an R helper via processx::run (never base::system2, which silently ignores `env=` on Windows!).
t4_run_r <- function(args, env_extra = character()) {
  processx::run(
    t4_rscript,
    c("--vanilla", args),
    env = t4_env(env_extra),
    error_on_status = FALSE
  )
}

## The documented build route of each tool as one process.
t4_build_command <- function(tool, src, out) {
  src <- normalizePath(src, winslash = "/", mustWork = TRUE)
  out <- normalizePath(out, winslash = "/", mustWork = FALSE)
  switch(
    tool,
    cerebronexus = list(
      t4_rscript,
      c(
        "--vanilla",
        file.path(t4_scripts, "build_cerebronexus.R"),
        src,
        out,
        paste0(out, "_work_", format(Sys.time(), "%H%M%OS3"))
      ),
      t4_cnx_env()
    ),
    shinycell = list(
      t4_rscript,
      c("--vanilla", file.path(t4_scripts, "build_shinycell.R"), src, out),
      c(R_LIBS = t4_glib, R_LIBS_USER = t4_glib)
    ),
    isee = list(
      t4_rscript,
      c("--vanilla", file.path(t4_scripts, "build_isee.R"), src, out),
      c(R_LIBS = t4_glib, R_LIBS_USER = t4_glib)
    ),
    cellxgene = list(
      t4_py,
      c(file.path(t4_scripts, "pytools.py"), "copy", src, out),
      character()
    ),
    vitessce = list(
      t4_py,
      c(file.path(t4_scripts, "pytools.py"), "vitessce", src, out),
      character()
    )
  )
}

## Run a build to the end; seconds and exit status.
t4_build <- function(tool, src, out, log) {
  cmd <- t4_build_command(tool, src, out)
  t0 <- proc.time()[["elapsed"]]
  p <- processx::process$new(
    cmd[[1]],
    cmd[[2]],
    env = t4_env(cmd[[3]]),
    stdout = log,
    stderr = "2>&1"
  )
  p$wait()
  list(seconds = proc.time()[["elapsed"]] - t0, status = p$get_exit_status())
}

## Start a build and kill its process tree after `after` seconds.
t4_build_killed <- function(tool, src, out, log, after) {
  cmd <- t4_build_command(tool, src, out)
  p <- processx::process$new(
    cmd[[1]],
    cmd[[2]],
    env = t4_env(cmd[[3]]),
    stdout = log,
    stderr = "2>&1",
    cleanup_tree = TRUE
  )
  Sys.sleep(after)
  alive <- p$is_alive()
  if (alive) {
    alive <- !inherits(tryCatch(p$kill_tree(), error = function(e) e), "error")
  }
  try(p$wait(10000), silent = TRUE)
  list(killed_while_running = alive, status = p$get_exit_status())
}

## Server for an artifact directory, started from that directory only.
## For CerebroNexus, an onLoad hook guarantees the exported Shiny App is 100% self-contained
## and cannot fall back to any CerebroNexus copy in R's base `.Library`.
t4_server_command <- function(tool, dir, port, state_dir = NULL) {
  shiny_cmd <- function(lib, forbid_cnx = FALSE) {
    guard <- if (forbid_cnx) {
      "setHook(packageEvent('CerebroNexus', 'onLoad'), function(...) stop('Exported App is not self-contained: attempted to load CerebroNexus!')); "
    } else {
      ""
    }
    list(
      t4_rscript,
      c(
        "--vanilla",
        "-e",
        sprintf(
          "%sshiny::runApp('.', port = %d, host = '127.0.0.1', launch.browser = FALSE)",
          guard,
          port
        )
      ),
      c(R_LIBS = lib, R_LIBS_USER = lib)
    )
  }
  switch(
    tool,
    cerebronexus = shiny_cmd(t4_glib, forbid_cnx = TRUE),
    shinycell = shiny_cmd(t4_glib),
    isee = shiny_cmd(t4_glib),
    cellxgene = list(
      t4_cellxgene,
      c(
        "launch",
        "--host",
        "127.0.0.1",
        "--port",
        as.character(port),
        "--user-generated-data-dir",
        normalizePath(
          state_dir %||% file.path(dir, "user-data"),
          winslash = "/",
          mustWork = FALSE
        ),
        "data.h5ad"
      ),
      c(
        HTTPS_PROXY = "http://127.0.0.1:9",
        HTTP_PROXY = "http://127.0.0.1:9",
        NO_PROXY = "127.0.0.1,localhost"
      )
    ),
    vitessce = list(
      t4_py,
      c(
        file.path(t4_scripts, "serve_vitessce.py"),
        normalizePath(dir, winslash = "/", mustWork = FALSE),
        as.character(port),
        t4_js
      ),
      character()
    )
  )
}

t4_start <- function(tool, dir, log, state_dir = NULL) {
  port <- httpuv::randomPort(host = "127.0.0.1")
  cmd <- t4_server_command(tool, dir, port, state_dir)
  t0 <- proc.time()[["elapsed"]]
  p <- processx::process$new(
    cmd[[1]],
    cmd[[2]],
    wd = dir,
    env = t4_env(cmd[[3]]),
    stdout = log,
    stderr = "2>&1",
    cleanup_tree = TRUE
  )
  list(
    proc = p,
    port = port,
    url = paste0("http://127.0.0.1:", port),
    t0 = t0,
    log = log
  )
}

t4_stop <- function(server) {
  if (server$proc$is_alive()) {
    try(server$proc$kill_tree(), silent = TRUE)
  }
  if (on_win && !is.null(server$proc$get_pid())) {
    try(
      system2(
        "taskkill",
        c("/F", "/T", "/PID", as.character(server$proc$get_pid())),
        stdout = FALSE,
        stderr = FALSE
      ),
      silent = TRUE
    )
  }
  try(server$proc$wait(5000), silent = TRUE)
  invisible(NULL)
}

t4_http_status <- function(url) {
  tryCatch(
    httr::status_code(httr::GET(url, httr::timeout(5))),
    error = function(e) NA_integer_
  )
}

t4_view_js <- c(
  shinycell = "(function(){var i=document.querySelector('#sc1a1oup1 img');return !!(i&&i.complete&&i.naturalWidth>100);})()",
  isee = "(function(){var i=document.querySelector('#ReducedDimensionPlot1 img');return !!(i&&i.complete&&i.naturalWidth>100);})()",
  cellxgene = "(function(){var c=document.querySelector('canvas.graph-canvas');return !!(c&&c.width>100&&c.height>100);})()",
  vitessce = "(function(){var c=document.querySelector('canvas#deckgl-overlay, canvas[id^=deckgl-overlay]');return !!(c&&c.width>100);})()"
)

t4_open <- function(tool, server, login = NULL, timeout = 180) {
  deadline <- Sys.time() + timeout
  status <- NA_integer_
  while (Sys.time() < deadline && server$proc$is_alive()) {
    status <- t4_http_status(server$url)
    if (!is.na(status)) {
      break
    }
    Sys.sleep(0.25)
  }
  out <- list(http = status, drawn = FALSE, seconds = NA_real_, page = NULL)
  if (is.na(status)) {
    return(out)
  }
  page <- bv_browser(tool)
  out$page <- page
  bv_goto(page, server$url)
  if (!is.null(login)) {
    out$login <- bv_login(page, login[[1]], login[[2]])
  }
  out$drawn <- if (identical(tool, "cerebronexus")) {
    bv_show_gene(page, "NKG7", timeout = timeout)
  } else {
    bv_wait_js(page, t4_view_js[[tool]], timeout = timeout)
  }
  out$seconds <- proc.time()[["elapsed"]] - server$t0
  out
}

## Cells in an artifact, read from its files via processx::run (NA when unreadable).
t4_cells <- function(tool, dir) {
  dir_fwd <- normalizePath(dir, winslash = "/", mustWork = FALSE)
  r_eval <- function(env_extra, expr) {
    res <- t4_run_r(c("-e", expr), env_extra = env_extra)
    if (res$status != 0L) {
      return(NA_integer_)
    }
    lines <- trimws(strsplit(res$stdout, "\r?\n")[[1L]])
    lines <- lines[nzchar(lines)]
    if (!length(lines)) {
      return(NA_integer_)
    }
    suppressWarnings(as.integer(utils::tail(lines, 1L)))
  }
  py_eval <- function(p) {
    res <- processx::run(
      t4_py,
      c(file.path(t4_scripts, "pytools.py"), "n_obs", p),
      env = t4_env(),
      error_on_status = FALSE
    )
    if (res$status != 0L) {
      return(NA_integer_)
    }
    lines <- trimws(strsplit(res$stdout, "\r?\n")[[1L]])
    lines <- lines[nzchar(lines)]
    if (!length(lines)) {
      return(NA_integer_)
    }
    suppressWarnings(as.integer(utils::tail(lines, 1L)))
  }
  value <- switch(
    tool,
    cerebronexus = r_eval(
      t4_cnx_env(),
      sprintf(
        "f <- list.files('%s', pattern='[.]crb$', full.names=TRUE); if (!length(f)) stop('no crb'); x <- CerebroNexus::readCerebro(f[1]); cat(length(x$getCellNames()), '\\n')",
        file.path(dir_fwd, "cerebro_app", "private-data")
      )
    ),
    shinycell = r_eval(
      c(R_LIBS = t4_glib, R_LIBS_USER = t4_glib),
      sprintf(
        "cat(nrow(readRDS('%s')), '\\n')",
        file.path(dir_fwd, "sc1meta.rds")
      )
    ),
    isee = r_eval(
      c(R_LIBS = t4_glib, R_LIBS_USER = t4_glib),
      sprintf(
        "suppressMessages(library(SingleCellExperiment)); cat(ncol(readRDS('%s')), '\\n')",
        file.path(dir_fwd, "sce.rds")
      )
    ),
    cellxgene = py_eval(file.path(dir_fwd, "data.h5ad")),
    vitessce = py_eval(file.path(dir_fwd, "data.zarr"))
  )
  if (length(value) == 1L) value else NA_integer_
}

t4_copy <- function(src, dest) {
  unlink(dest, recursive = TRUE)
  dir.create(dest, recursive = TRUE, showWarnings = FALSE)
  if (dir.exists(src)) {
    file.copy(
      list.files(src, all.files = TRUE, no.. = TRUE, full.names = TRUE),
      dest,
      recursive = TRUE,
      copy.mode = TRUE
    )
  }
  normalizePath(dest, winslash = "/", mustWork = TRUE)
}

t4_app_dir <- function(tool, artifact) {
  if (identical(tool, "cerebronexus")) {
    file.path(artifact, "cerebro_app")
  } else {
    artifact
  }
}
