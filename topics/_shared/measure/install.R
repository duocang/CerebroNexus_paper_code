# Installs one revision of CerebroNexus from `git archive` into <cache>/lib/<sha12> (its source into
# <cache>/src/<sha12>) and returns list(sha, s12, src, lib, version). A revision that is already installed is reused;
# only committed code is installed. `repo` is a clone of CerebroNexus, `ref` any revision it can resolve.
install_revision <- function(repo, ref, cache, die = function(...) stop(..., call. = FALSE)) {
  on_windows <- .Platform$OS.type == "windows"
  git <- function(...) system2("git", c("-C", shQuote(repo), ...), stdout = TRUE, stderr = FALSE)
  sha <- tryCatch(
    git("rev-parse", "--verify", "--quiet", shQuote(paste0(ref, "^{commit}")))[[1L]],
    error = function(e) NA_character_,
    warning = function(w) NA_character_
  )
  if (is.na(sha)) {
    die("cannot resolve revision: ", ref, " in ", repo)
  }
  s12 <- substr(sha, 1L, 12L)
  src <- file.path(cache, "src", s12)
  lib <- file.path(cache, "lib", s12)
  r_bin <- file.path(R.home("bin"), if (on_windows) "R.exe" else "R")
  if (!dir.exists(file.path(src, "inst"))) {
    dir.create(src, recursive = TRUE, showWarnings = FALSE)
    tarball <- tempfile(fileext = ".tar")
    if (system2("git", c("-C", shQuote(repo), "archive", "--format=tar", "-o", shQuote(tarball), sha)) != 0L) {
      die("git archive failed")
    }
    utils::untar(tarball, exdir = src, tar = "internal")
    unlink(tarball)
  }
  if (!dir.exists(file.path(lib, "CerebroNexus"))) {
    dir.create(lib, recursive = TRUE, showWarnings = FALSE)
    log <- file.path(cache, paste0("install-", s12, ".log"))
    rc <- system2(
      r_bin,
      c("CMD", "INSTALL", "--no-docs", "--no-multiarch", paste0("--library=", shQuote(lib)), shQuote(src)),
      stdout = log,
      stderr = log
    )
    if (rc != 0L) {
      unlink(file.path(lib, "CerebroNexus"), recursive = TRUE)
      die("R CMD INSTALL failed; see ", log)
    }
  }
  list(
    sha = sha,
    s12 = s12,
    src = src,
    lib = lib,
    version = read.dcf(file.path(src, "DESCRIPTION"), "Version")[[1L]]
  )
}
