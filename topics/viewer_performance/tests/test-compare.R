# compare.R gives the verdicts of a run folder: a revision against the baseline, and two copies of one revision as the
# noise of the machine. Run from the root of this repository:
#   Rscript -e 'testthat::test_dir("topics/viewer_performance/tests")'
library(testthat)
topic <- if (
  file.exists(file.path(getwd(), "scripts", "spatial", "compare.R"))
) {
  getwd()
} else if (
  file.exists(file.path(getwd(), "..", "scripts", "spatial", "compare.R"))
) {
  normalizePath(file.path(getwd(), ".."))
} else {
  normalizePath(file.path(getwd(), "topics", "viewer_performance"))
}

fake_run <- function(rounds = 5L, revisions = "X@1=a,X@2=a,Y=b") {
  d <- tempfile("vp-run-")
  dir.create(d)
  raw <- expand.grid(
    round = seq_len(rounds),
    scenario = c("allen", "cosmx"),
    metric = c("load", "overview"),
    revision = c("X@1", "X@2", "Y"),
    stringsAsFactors = FALSE
  )
  set.seed(1)
  raw$value_ms <- round(
    100 *
      ifelse(raw$revision == "Y", 1.5, 1) *
      (1 + stats::rnorm(nrow(raw), 0, 0.02)),
    1
  )
  raw$status <- "ok"
  utils::write.table(
    raw,
    file.path(d, "raw.tsv"),
    sep = "\t",
    quote = FALSE,
    row.names = FALSE
  )
  writeLines(
    c(
      "key\tvalue",
      paste0("rounds\t", rounds),
      paste0("revisions\t", revisions),
      "failed_sessions\t0",
      "host_busy_sessions\t0"
    ),
    file.path(d, "manifest.tsv")
  )
  d
}
run_compare <- function(d, ...) {
  system2(
    file.path(R.home("bin"), "Rscript"),
    c(
      shQuote(file.path(topic, "scripts", "spatial", "compare.R")),
      shQuote(d),
      ...
    ),
    stdout = TRUE,
    stderr = TRUE
  )
}

test_that("a slower revision is named, and a copy of the baseline is not", {
  d <- fake_run()
  out <- run_compare(d)
  expect_true(file.exists(file.path(d, "summary.md")))
  y <- grep("| Y |", out, value = TRUE, fixed = TRUE)
  x2 <- grep("| X@2 |", out, value = TRUE, fixed = TRUE)
  expect_length(y, 4L)
  expect_true(all(grepl("slower", y)))
  expect_length(x2, 4L)
  expect_true(all(grepl("not resolved", x2)))
})

test_that("--baseline picks the baseline, and 3 rounds cannot decide", {
  out <- run_compare(fake_run(), "--baseline", "Y")
  expect_true(any(grepl("Baseline: Y", out, fixed = TRUE)))
  out3 <- run_compare(fake_run(3L))
  expect_true(any(grepl("too few rounds", out3, fixed = TRUE)))
  expect_true(any(grepl("only 3 rounds", out3, fixed = TRUE)))
})

test_that("the baseline is the first revision named, not the first in the alphabet", {
  out <- run_compare(fake_run(revisions = "Y=b,X@1=a,X@2=a"))
  expect_true(any(grepl("Baseline: Y", out, fixed = TRUE)))
  expect_true(any(grepl("| X@1 |", out, fixed = TRUE)))
})
