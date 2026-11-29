# Unified CerebroNexus revision resolution, worktree dirty check, isolated installation,
# runtime version/commit assertion, and standard run-folder naming for all non-frozen topics.
#
# Rules:
#   1. No default revision: `--ref <branch|tag|sha>` (or batch `CNX_RESOLVED_SHA`) is required.
#   2. Worktree-aware dirty check: if `ref` is a local branch checked out in any git worktree,
#      uncommitted tracked changes in THAT worktree stop the run unless `allow_dirty = TRUE`.
#   3. Isolated install: `git archive <sha>` -> `<cache>/src/<sha12>`, `R CMD INSTALL` -> `<cache>/lib/<sha12>`,
#      writing `<lib>/CerebroNexus/CNX_STAMP` (`sha=<40hex>` + `version=<ver>`).
#   4. Runtime assertion: `assert_cerebronexus()` verifies both `packageVersion("CerebroNexus")`
#      and `CNX_STAMP` against the expected SHA and version, preventing silent fallback to system libraries.

cnx_default_repo <- function(start_dir = getwd()) {
  for (env_name in c("CEREBRONEXUS_REPO", "CEREBRONEXUS_CLONE")) {
    val <- Sys.getenv(env_name, "")
    if (nzchar(val)) {
      return(normalizePath(val, winslash = "/", mustWork = FALSE))
    }
  }
  d <- normalizePath(start_dir, winslash = "/", mustWork = FALSE)
  repeat {
    cand <- file.path(dirname(d), "CerebroNexus")
    if (
      file.exists(file.path(d, "topics")) &&
        (dir.exists(file.path(cand, ".git")) ||
          file.exists(file.path(cand, ".git")))
    ) {
      return(normalizePath(cand, winslash = "/", mustWork = FALSE))
    }
    parent <- dirname(d)
    if (identical(parent, d)) {
      break
    }
    d <- parent
  }
  normalizePath(
    file.path(start_dir, "..", "CerebroNexus"),
    winslash = "/",
    mustWork = FALSE
  )
}

cnx_default_cache <- function() {
  val <- Sys.getenv("CNX_CACHE", Sys.getenv("PERF_CACHE", ""))
  if (nzchar(val)) {
    return(normalizePath(val, winslash = "/", mustWork = FALSE))
  }
  if (.Platform$OS.type == "windows") {
    base <- Sys.getenv("LOCALAPPDATA", tempdir())
  } else {
    base <- Sys.getenv(
      "XDG_CACHE_HOME",
      file.path(Sys.getenv("HOME"), ".cache")
    )
  }
  normalizePath(
    file.path(base, "cerebronexus-paper-cache"),
    winslash = "/",
    mustWork = FALSE
  )
}

cnx_git <- function(repo, args) {
  res <- suppressWarnings(system2(
    "git",
    c("-c", "safe.directory=*", "-C", repo, args),
    stdout = TRUE,
    stderr = FALSE
  ))
  status <- attr(res, "status")
  list(status = if (is.null(status)) 0L else as.integer(status), out = res)
}

cnx_adapt_worktree_path <- function(p) {
  p <- trimws(p)
  if (
    .Platform$OS.type != "windows" && grepl("^[A-Za-z]:/", p) && !dir.exists(p)
  ) {
    wsl <- Sys.which("wslpath")
    if (nzchar(wsl)) {
      conv <- suppressWarnings(system2(
        wsl,
        c("-u", p),
        stdout = TRUE,
        stderr = FALSE
      ))
      if (length(conv) && nzchar(conv[[1L]])) return(trimws(conv[[1L]]))
    }
  }
  p
}

cnx_find_branch_worktree <- function(repo, branch_name) {
  res <- cnx_git(repo, c("worktree", "list", "--porcelain"))
  if (res$status != 0L || !length(res$out)) {
    return(NA_character_)
  }
  target <- paste0("refs/heads/", branch_name)
  cur_wt <- NA_character_
  for (line in c(res$out, "")) {
    line <- trimws(sub("\r$", "", line))
    if (!nzchar(line)) {
      cur_wt <- NA_character_
    } else if (startsWith(line, "worktree ")) {
      cur_wt <- cnx_adapt_worktree_path(substring(line, 10L))
    } else if (
      startsWith(line, "branch ") && identical(substring(line, 8L), target)
    ) {
      return(cur_wt)
    }
  }
  NA_character_
}

resolve_cerebronexus <- function(
  ref = NULL,
  repo = NULL,
  allow_dirty = FALSE,
  die = function(...) stop(..., call. = FALSE)
) {
  batch_sha <- Sys.getenv("CNX_RESOLVED_SHA", "")
  batch_ref <- Sys.getenv("CNX_RESOLVED_REF", "")
  if (is.null(ref) || !nzchar(trimws(as.character(ref)))) {
    if (nzchar(batch_sha)) {
      ref <- batch_sha
    } else {
      die(
        "--ref <branch|tag|sha> is required (no default CerebroNexus revision)."
      )
    }
  }
  ref <- trimws(as.character(ref))
  allow_dirty <- isTRUE(allow_dirty) ||
    identical(Sys.getenv("CNX_ALLOW_DIRTY", ""), "1")
  repo <- if (is.null(repo) || !nzchar(repo)) {
    cnx_default_repo()
  } else {
    normalizePath(repo, winslash = "/", mustWork = FALSE)
  }
  if (
    !dir.exists(file.path(repo, ".git")) &&
      !file.exists(file.path(repo, ".git"))
  ) {
    die(
      "CerebroNexus git repository not found at: ",
      repo,
      " (pass --cerebro-repo or set CEREBRONEXUS_REPO)"
    )
  }

  rev <- cnx_git(
    repo,
    c("rev-parse", "--verify", "--quiet", paste0(ref, "^{commit}"))
  )
  if (
    rev$status != 0L ||
      !length(rev$out) ||
      !grepl("^[0-9a-f]{40}$", trimws(rev$out[[1L]]))
  ) {
    die("Cannot resolve CerebroNexus revision '", ref, "' in ", repo)
  }
  sha <- trimws(rev$out[[1L]])

  # Check if `ref` names a local branch checked out in a worktree
  dirty <- identical(Sys.getenv("CNX_WORKTREE_DIRTY", ""), "1")
  worktree_checked <- NA_character_
  check_branch <- if (nzchar(batch_ref) && identical(ref, batch_sha)) {
    batch_ref
  } else {
    ref
  }
  if (
    !grepl("^[0-9a-f]{7,40}$", check_branch) ||
      cnx_git(
        repo,
        c(
          "show-ref",
          "--verify",
          "--quiet",
          paste0("refs/heads/", check_branch)
        )
      )$status ==
        0L
  ) {
    branch_clean <- sub("^refs/heads/", "", check_branch)
    if (
      cnx_git(
        repo,
        c(
          "show-ref",
          "--verify",
          "--quiet",
          paste0("refs/heads/", branch_clean)
        )
      )$status ==
        0L
    ) {
      wt <- cnx_find_branch_worktree(repo, branch_clean)
      if (!is.na(wt) && dir.exists(wt)) {
        worktree_checked <- wt
        st <- cnx_git(wt, c("status", "--porcelain", "--untracked-files=no"))
        if (
          st$status == 0L && length(st$out) > 0L && any(nzchar(trimws(st$out)))
        ) {
          if (!allow_dirty) {
            die(
              "Branch '",
              branch_clean,
              "' has uncommitted changes in worktree ",
              wt,
              ". Commit them first so the measured code matches a commit SHA, or pass --allow-dirty."
            )
          }
          dirty <- TRUE
          message(
            "WARNING: worktree ",
            wt,
            " has uncommitted changes; measuring committed HEAD ",
            substr(sha, 1L, 12L),
            " (marked dirty)."
          )
        }
      }
    }
  }

  desc_lines <- cnx_git(repo, c("show", paste0(sha, ":DESCRIPTION")))
  if (desc_lines$status != 0L || !length(desc_lines$out)) {
    die("Cannot read DESCRIPTION from commit ", sha, " in ", repo)
  }
  ver_line <- grep("^Version:[[:space:]]*", desc_lines$out, value = TRUE)
  if (!length(ver_line)) {
    die("No Version field in DESCRIPTION at ", sha)
  }
  version <- trimws(sub("^Version:[[:space:]]*", "", ver_line[[1L]]))

  list(
    ref = if (nzchar(batch_ref) && identical(ref, batch_sha)) {
      batch_ref
    } else {
      ref
    },
    sha = sha,
    s12 = substr(sha, 1L, 12L),
    s7 = substr(sha, 1L, 7L),
    version = version,
    repo = repo,
    dirty = dirty,
    worktree = worktree_checked
  )
}

read_cnx_stamp <- function(pkg_dir) {
  stamp_file <- file.path(pkg_dir, "CNX_STAMP")
  if (!file.exists(stamp_file)) {
    return(list(sha = NA_character_, version = NA_character_))
  }
  lines <- trimws(readLines(stamp_file, warn = FALSE))
  kv <- strsplit(lines[grepl("=", lines, fixed = TRUE)], "=", fixed = TRUE)
  out <- stats::setNames(
    vapply(kv, function(x) paste(x[-1L], collapse = "="), ""),
    vapply(kv, `[`, "", 1L)
  )
  list(sha = unname(out["sha"]), version = unname(out["version"]))
}

install_cerebronexus <- function(
  ref = NULL,
  repo = NULL,
  cache = NULL,
  extra_libs = character(),
  allow_dirty = FALSE,
  die = function(...) stop(..., call. = FALSE)
) {
  info <- if (is.list(ref) && !is.null(ref$sha)) {
    ref
  } else {
    resolve_cerebronexus(
      ref = ref,
      repo = repo,
      allow_dirty = allow_dirty,
      die = die
    )
  }
  cache <- if (is.null(cache) || !nzchar(cache)) {
    cnx_default_cache()
  } else {
    normalizePath(cache, winslash = "/", mustWork = FALSE)
  }
  src <- file.path(cache, "src", info$s12)
  lib <- file.path(cache, "lib", info$s12)
  dir.create(cache, recursive = TRUE, showWarnings = FALSE)

  if (!file.exists(file.path(src, "DESCRIPTION"))) {
    unlink(src, recursive = TRUE)
    dir.create(src, recursive = TRUE, showWarnings = FALSE)
    tarball <- tempfile(
      pattern = paste0("cnx_", info$s12, "_"),
      fileext = ".tar"
    )
    on.exit(unlink(tarball), add = TRUE)
    rc <- system2(
      "git",
      c(
        "-c",
        "safe.directory=*",
        "-C",
        info$repo,
        "archive",
        "--format=tar",
        "-o",
        tarball,
        info$sha
      )
    )
    if (rc != 0L) {
      die("git archive failed for ", info$sha)
    }
    utils::untar(tarball, exdir = src, tar = "internal")
  }

  pkg_dir <- file.path(lib, "CerebroNexus")
  stamp <- read_cnx_stamp(pkg_dir)
  has_rdb <- file.exists(file.path(pkg_dir, "R", "CerebroNexus.rdb"))
  if (
    !has_rdb ||
      !identical(stamp$sha, info$sha) ||
      !identical(stamp$version, info$version)
  ) {
    if (has_rdb && is.na(stamp$sha)) {
      # Existing pre-refactor install in cache/lib/<sha12>: verify Version matches and write CNX_STAMP
      inst_ver <- tryCatch(
        as.character(read.dcf(file.path(pkg_dir, "DESCRIPTION"), "Version")[[
          1L
        ]]),
        error = function(e) ""
      )
      if (
        identical(inst_ver, info$version) && identical(basename(lib), info$s12)
      ) {
        writeLines(
          c(paste0("sha=", info$sha), paste0("version=", info$version)),
          file.path(pkg_dir, "CNX_STAMP")
        )
        stamp <- read_cnx_stamp(pkg_dir)
      }
    }
  }
  if (
    !file.exists(file.path(pkg_dir, "R", "CerebroNexus.rdb")) ||
      !identical(stamp$sha, info$sha)
  ) {
    unlink(pkg_dir, recursive = TRUE)
    dir.create(lib, recursive = TRUE, showWarnings = FALSE)
    log_file <- file.path(cache, paste0("install-", info$s12, ".log"))
    r_exe <- file.path(
      R.home("bin"),
      if (.Platform$OS.type == "windows") "R.exe" else "R"
    )
    old_rlibs <- Sys.getenv("R_LIBS", unset = NA_character_)
    if (length(extra_libs)) {
      Sys.setenv(
        R_LIBS = paste(
          c(extra_libs, .libPaths()),
          collapse = .Platform$path.sep
        )
      )
      on.exit(
        if (is.na(old_rlibs)) {
          Sys.unsetenv("R_LIBS")
        } else {
          Sys.setenv(R_LIBS = old_rlibs)
        },
        add = TRUE
      )
    }
    message(
      "Installing CerebroNexus ",
      info$version,
      " (",
      info$s12,
      ") into ",
      lib,
      " ..."
    )
    rc <- system2(
      r_exe,
      c(
        "CMD",
        "INSTALL",
        "--no-docs",
        "--no-multiarch",
        paste0("--library=", lib),
        src
      ),
      stdout = log_file,
      stderr = log_file
    )
    if (rc != 0L) {
      unlink(pkg_dir, recursive = TRUE)
      die("R CMD INSTALL failed for ", info$s12, "; see ", log_file)
    }
    writeLines(
      c(paste0("sha=", info$sha), paste0("version=", info$version)),
      file.path(pkg_dir, "CNX_STAMP")
    )
  }

  info$src <- normalizePath(src, winslash = "/", mustWork = TRUE)
  info$lib <- normalizePath(lib, winslash = "/", mustWork = TRUE)
  info$demos <- sub(
    "\\.crb$",
    "",
    list.files(file.path(info$src, "inst", "extdata", "examples"), "\\.crb$")
  )
  info
}

assert_cerebronexus <- function(
  expected_sha = Sys.getenv("CNX_EXPECTED_SHA", ""),
  expected_version = Sys.getenv("CNX_EXPECTED_VERSION", "")
) {
  if (!("CerebroNexus" %in% loadedNamespaces())) {
    suppressPackageStartupMessages(library(CerebroNexus))
  }
  pkg_dir <- find.package("CerebroNexus")
  actual_ver <- as.character(utils::packageVersion("CerebroNexus"))
  stamp <- read_cnx_stamp(pkg_dir)
  if (!nzchar(expected_version) && !nzchar(expected_sha)) {
    stop(
      "assert_cerebronexus: neither expected_sha nor expected_version was provided.",
      call. = FALSE
    )
  }
  if (nzchar(expected_version) && !identical(actual_ver, expected_version)) {
    stop(
      sprintf(
        "CerebroNexus version mismatch! Loaded %s from '%s', but expected %s (sha %s).",
        actual_ver,
        pkg_dir,
        expected_version,
        expected_sha
      ),
      call. = FALSE
    )
  }
  if (nzchar(expected_sha)) {
    if (is.na(stamp$sha) || !identical(stamp$sha, expected_sha)) {
      stop(
        sprintf(
          "CerebroNexus commit stamp mismatch! Package at '%s' has stamp '%s', expected '%s'. Refusing to run unverified library.",
          pkg_dir,
          stamp$sha,
          expected_sha
        ),
        call. = FALSE
      )
    }
  }
  invisible(list(version = actual_ver, sha = stamp$sha, path = pkg_dir))
}

format_run_id <- function(
  version,
  sha,
  timestamp = Sys.time(),
  tag = "",
  dirty = FALSE,
  partial = FALSE
) {
  paste0(
    format(timestamp, "%Y%m%d-%H%M%S"),
    "_",
    version,
    "_",
    substr(sha, 1L, 7L),
    if (nzchar(tag)) paste0("_", tag) else "",
    if (isTRUE(dirty)) "_dirty" else "",
    if (isTRUE(partial)) "_partial" else ""
  )
}

latest_complete_run <- function(dir_path, required_file = NULL) {
  if (!dir.exists(dir_path)) {
    stop("Results directory does not exist: ", dir_path, call. = FALSE)
  }
  dirs <- list.dirs(dir_path, recursive = FALSE, full.names = TRUE)
  dirs <- dirs[!grepl("(_partial|^_)", basename(dirs))]
  if (!is.null(required_file)) {
    dirs <- dirs[file.exists(file.path(dirs, required_file))]
  }
  if (!length(dirs)) {
    stop("No complete run found in: ", dir_path, call. = FALSE)
  }
  dirs[order(basename(dirs))][[length(dirs)]]
}

# CLI entry point for shell scripts:
#   Rscript topics/_shared/revision.R resolve --ref <ref> [--cerebro-repo <dir>] [--allow-dirty]
#   Rscript topics/_shared/revision.R install --ref <ref> [--cerebro-repo <dir>] [--cache <dir>] [--allow-dirty]
if (sys.nframe() == 0L) {
  ca <- commandArgs(trailingOnly = TRUE)
  if (length(ca) >= 1L && ca[[1L]] %in% c("resolve", "install")) {
    mode <- ca[[1L]]
    rest <- ca[-1L]
    ref <- NULL
    repo <- NULL
    cache <- NULL
    allow_dirty <- FALSE
    i <- 1L
    while (i <= length(rest)) {
      a <- rest[[i]]
      if (a == "--ref" && i < length(rest)) {
        ref <- rest[[i + 1L]]
        i <- i + 2L
      } else if (a == "--cerebro-repo" && i < length(rest)) {
        repo <- rest[[i + 1L]]
        i <- i + 2L
      } else if (a == "--cache" && i < length(rest)) {
        cache <- rest[[i + 1L]]
        i <- i + 2L
      } else if (a == "--allow-dirty") {
        allow_dirty <- TRUE
        i <- i + 1L
      } else {
        stop("Unknown argument to revision.R: ", a, call. = FALSE)
      }
    }
    res <- if (mode == "install") {
      install_cerebronexus(
        ref = ref,
        repo = repo,
        cache = cache,
        allow_dirty = allow_dirty
      )
    } else {
      resolve_cerebronexus(ref = ref, repo = repo, allow_dirty = allow_dirty)
    }
    for (k in c(
      "ref",
      "sha",
      "s12",
      "s7",
      "version",
      "repo",
      "dirty",
      if (mode == "install") c("src", "lib")
    )) {
      cat(sprintf(
        "%s=%s\n",
        k,
        if (is.logical(res[[k]])) as.integer(res[[k]]) else res[[k]]
      ))
    }
  }
}
