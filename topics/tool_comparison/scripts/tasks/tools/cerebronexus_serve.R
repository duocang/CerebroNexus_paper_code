# Usage: cerebronexus_serve.R <crb> <port>
# Serves a CRB with the requested CerebroNexus revision after asserting both version and commit SHA.
here <- dirname(normalizePath(
  sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[[1L]]),
  winslash = "/"
))
source(file.path(
  dirname(dirname(dirname(dirname(here)))),
  "_shared",
  "revision.R"
))
suppressMessages(library(CerebroNexus))
v <- assert_cerebronexus()
cat("CerebroNexus version:", v$version, "sha:", v$sha, "\n")

a <- commandArgs(TRUE)
app <- launchCerebro(mode = "closed", crb_file_to_load = a[1])
shiny::runApp(
  app,
  host = "127.0.0.1",
  port = as.integer(a[2]),
  launch.browser = FALSE
)
