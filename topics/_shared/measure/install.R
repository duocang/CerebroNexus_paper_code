# Shared wrapper kept for measurement harnesses: delegates directly to topics/_shared/revision.R
local({
  this_dir <- dirname(normalizePath(
    sys.frame(1)$ofile %||% "topics/_shared/measure/install.R",
    winslash = "/",
    mustWork = FALSE
  ))
  rev_file <- file.path(dirname(this_dir), "revision.R")
  if (!file.exists(rev_file)) {
    rev_file <- normalizePath(
      "topics/_shared/revision.R",
      winslash = "/",
      mustWork = TRUE
    )
  }
  source(rev_file, local = globalenv())
})

install_revision <- function(
  repo,
  ref,
  cache = NULL,
  allow_dirty = FALSE,
  die = function(...) stop(..., call. = FALSE)
) {
  install_cerebronexus(
    ref = ref,
    repo = repo,
    cache = cache,
    allow_dirty = allow_dirty,
    die = die
  )
}
