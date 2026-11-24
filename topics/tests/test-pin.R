# Every topic measures the one revision named in topics/cerebronexus.pin. Run from the root of this repository:
#   Rscript -e 'testthat::test_file("topics/tests/test-pin.R")'
library(testthat)
topics <- if (file.exists(file.path(getwd(), "cerebronexus.pin"))) {
  getwd()
} else if (file.exists(file.path(getwd(), "..", "cerebronexus.pin"))) {
  normalizePath(file.path(getwd(), ".."))
} else {
  normalizePath(file.path(getwd(), "topics"))
}
source(file.path(topics, "_shared", "pin.R"))
pin <- read_pin(file.path(topics, "cerebronexus.pin"))
test_that("the pin is a full commit hash with a version", {
  expect_match(pin$commit, "^[0-9a-f]{40}$")
  expect_match(pin$version, "^[0-9]+[.][0-9]+[.][0-9]+$")
})

test_that("interface_figures keeps no copy of the pin: its run.sh reads cerebronexus.pin", {
  expect_false(file.exists(file.path(
    topics,
    "interface_figures",
    "cerebronexus.lock"
  )))
  src <- paste(
    readLines(file.path(topics, "interface_figures", "run.sh"), warn = FALSE),
    collapse = "
"
  )
  expect_true(grepl("cerebronexus.pin", src, fixed = TRUE))
})

test_that("the run scripts take the pin as their default revision, not HEAD", {
  for (f in c(
    "app_export/standard/run.R",
    "builder_performance/standard/run.R"
  )) {
    src <- paste(readLines(file.path(topics, f), warn = FALSE), collapse = "\n")
    expect_true(grepl("read_pin()", src, fixed = TRUE), info = f)
    expect_false(
      grepl('is.null(opt$candidate)) "HEAD"', src, fixed = TRUE),
      info = f
    )
  }
})
