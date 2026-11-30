# Smoke test of the measured revision (run_all.sh --check): start its Viewer on the example data it ships, open the
# projection page in headless Chrome and wait until Shiny is connected and the plot is drawn. Measures nothing.
# Needs R_LIBS with the --ref library first and CNX_EXPECTED_SHA / CNX_EXPECTED_VERSION (run_all.sh sets both).
#
#   Rscript topics/_shared/smoke_viewer.R
here <- dirname(normalizePath(
  sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[[1L]]),
  winslash = "/"
))
source(file.path(here, "revision.R"))
suppressMessages(library(CerebroNexus))
v <- assert_cerebronexus()
crb <- system.file(
  "extdata",
  "examples",
  "example.crb",
  package = "CerebroNexus"
)
if (!nzchar(crb)) {
  stop(
    "the installed CerebroNexus has no extdata/examples/example.crb",
    call. = FALSE
  )
}

port <- httpuv::randomPort()
url <- sprintf("http://127.0.0.1:%d/?page=projection", port)
server <- callr::r_bg(
  function(crb, port) {
    app <- CerebroNexus::launchCerebro(mode = "closed", crb_file_to_load = crb)
    shiny::runApp(app, host = "127.0.0.1", port = port, launch.browser = FALSE)
  },
  args = list(crb = crb, port = port),
  supervise = TRUE
)
on.exit(server$kill(), add = TRUE)

up <- FALSE
for (i in seq_len(120)) {
  # the server answers
  up <- tryCatch(
    {
      con <- url(sprintf("http://127.0.0.1:%d/", port))
      on.exit(close(con), add = FALSE)
      length(readLines(con, n = 1L, warn = FALSE)) > 0L
    },
    error = function(e) FALSE
  )
  if (up || !server$is_alive()) {
    break
  }
  Sys.sleep(0.5)
}
if (!up) {
  stop(
    "the Viewer did not answer: ",
    paste(server$read_all_error_lines(), collapse = "\n"),
    call. = FALSE
  )
}

b <- chromote::ChromoteSession$new()
on.exit(b$close(), add = TRUE)
invisible(b$Page$navigate(url))
state <- NULL
for (i in seq_len(120)) {
  # Shiny connected and a plot drawn
  state <- b$Runtime$evaluate(
    "JSON.stringify({shiny: !!(window.Shiny && Shiny.shinyapp && Shiny.shinyapp.isConnected()),
                     canvas: document.querySelectorAll('canvas').length})"
  )$result$value
  s <- jsonlite::fromJSON(state)
  if (isTRUE(s$shiny) && s$canvas > 0L) {
    break
  }
  Sys.sleep(0.5)
}
s <- jsonlite::fromJSON(state)
if (!isTRUE(s$shiny) || s$canvas < 1L) {
  stop("the Viewer page did not connect or draw (", state, ")", call. = FALSE)
}
cat(sprintf(
  "Viewer %s (%s) drew the example projection in Chrome\n",
  v$version,
  substr(v$sha, 1L, 12L)
))
