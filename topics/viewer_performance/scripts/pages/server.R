# Starts one Viewer for one CRB from an installed CerebroNexus library. Configuration is read
# from environment variables so the measured process has no other inputs:
#   PERF_LIB (library holding the candidate), CNX_EXPECTED_SHA, CNX_EXPECTED_VERSION,
#   PERF_CRB, PERF_PORT, and PERF_CRB2 (optional: a second CRB).
lib <- normalizePath(Sys.getenv("PERF_LIB"), winslash = "/", mustWork = TRUE)
crb <- normalizePath(Sys.getenv("PERF_CRB"), winslash = "/", mustWork = TRUE)
port <- as.integer(Sys.getenv("PERF_PORT"))

.libPaths(c(lib, .libPaths()))
here <- dirname(normalizePath(
  sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[[1L]]),
  winslash = "/"
))
source(file.path(dirname(dirname(dirname(here))), "_shared", "revision.R"))

verified <- assert_cerebronexus(
  expected_sha = Sys.getenv("CNX_EXPECTED_SHA", ""),
  expected_version = Sys.getenv("CNX_EXPECTED_VERSION", "")
)
installed <- normalizePath(verified$path, winslash = "/", mustWork = TRUE)
if (!startsWith(installed, lib)) {
  stop(
    "CerebroNexus resolves to ",
    installed,
    ", not to the candidate library ",
    lib,
    call. = FALSE
  )
}
cat(sprintf(
  "PERF_INFO version=%s sha=%s path=%s\n",
  verified$version,
  verified$sha,
  installed
))

files <- c("Demo dataset" = crb)
crb2 <- Sys.getenv("PERF_CRB2", "")
if (nzchar(crb2)) {
  files <- c(
    files,
    "Second dataset" = normalizePath(crb2, winslash = "/", mustWork = TRUE)
  )
}
app <- CerebroNexus::launchCerebro(mode = "closed", crb_file_to_load = files)
shiny::runApp(app, host = "127.0.0.1", port = port, launch.browser = FALSE)
