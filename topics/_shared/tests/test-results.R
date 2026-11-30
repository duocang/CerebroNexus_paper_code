# The rules for results (results.R): measuring code fixed per contract, only results of the current contract, one
# result set per suite. The last test checks the repository itself, so a change to measuring code, or a result of an
# older harness, fails the tests until it is resolved.
library(testthat)
shared <- if (file.exists(file.path(getwd(), "results.R"))) {
  getwd()
} else if (file.exists(file.path(getwd(), "..", "results.R"))) {
  normalizePath(file.path(getwd(), ".."))
} else {
  normalizePath(file.path(getwd(), "topics", "_shared"))
}
source(file.path(shared, "results.R"))

write_lines <- function(path, lines, eol = "\n") {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  con <- file(path, "wb")
  writeBin(charToRaw(paste0(paste(lines, collapse = eol), eol)), con)
  close(con)
}
manifest <- function(run, contract) {
  dir.create(run, recursive = TRUE, showWarnings = FALSE)
  write_lines(
    file.path(run, "manifest.tsv"),
    c("key\tvalue", if (!is.na(contract)) paste0("contract\t", contract))
  )
}
# A topics folder with one topic `t` whose suite `s` has measuring code naming contract c-v2.
fake <- function() {
  root <- tempfile("topics")
  write_lines(
    file.path(root, "t", "scripts", "run.R"),
    c("contract <- \"c-v2\"", "x <- 1")
  )
  write_lines(file.path(root, "t", "scripts", "plot.R"), "plot(1)")
  write_lines(file.path(root, "_shared", "measure", "lib.R"), "y <- 2")
  row <- data.frame(
    topic = "t",
    suite = "s",
    results = "results/s",
    contract = "c-v2",
    harness = "scripts/*.R !scripts/plot.R ../_shared/measure/*.R",
    fingerprint = "",
    stringsAsFactors = FALSE
  )
  row$id <- "t/s"
  row$fingerprint <- harness_fingerprint(file.path(root, "t"), row$harness)
  list(root = root, row = row)
}

test_that("the measuring files are the globs of the suite, without the excluded ones, in a fixed order", {
  f <- fake()
  files <- harness_files(file.path(f$root, "t"), f$row$harness)
  expect_equal(
    names(files),
    c("../_shared/measure/lib.R", "scripts/run.R")
  )
})

test_that("the fingerprint follows the content and the names, not the line ends", {
  f <- fake()
  td <- file.path(f$root, "t")
  fp <- f$row$fingerprint
  expect_match(fp, "^[0-9a-f]{32}$")
  # a CRLF checkout of the same files gives the same fingerprint
  write_lines(
    file.path(td, "scripts", "run.R"),
    c("contract <- \"c-v2\"", "x <- 1"),
    eol = "\r\n"
  )
  expect_identical(harness_fingerprint(td, f$row$harness), fp)
  # a file left out does not count
  write_lines(file.path(td, "scripts", "plot.R"), "plot(2)")
  expect_identical(harness_fingerprint(td, f$row$harness), fp)
  # a changed line does
  write_lines(
    file.path(td, "scripts", "run.R"),
    c("contract <- \"c-v2\"", "x <- 2")
  )
  expect_false(identical(harness_fingerprint(td, f$row$harness), fp))
  expect_error(harness_fingerprint(td, "nothing/*.R"), "no file matches")
})

test_that("a suite with unchanged code and results of its contract passes", {
  f <- fake()
  rd <- file.path(f$root, "t", "results", "s")
  manifest(file.path(rd, "20261130-010603_8.0.0_aaaaaaa"), "c-v2")
  manifest(file.path(rd, "20261130-010603_8.5.7_bbbbbbb"), "c-v2")
  manifest(file.path(rd, "20261201-090000_8.5.8_ccccccc_partial"), "c-v1") # not a result: ignored
  manifest(file.path(rd, "20261125-100000_8.5.7_bbbbbbb"), "c-v2")
  manifest(file.path(rd, "20261125-100000_8.5.7_bbbbbbb_base"), "c-v2") # a noise set
  res <- check_suite(f$row, f$root)
  expect_length(res$problems, 0L)
  expect_equal(
    basename(res$runs),
    c("20261130-010603_8.0.0_aaaaaaa", "20261130-010603_8.5.7_bbbbbbb")
  )
  expect_length(res$noise, 2L)
  # no results at all: passes, nothing to draw
  f2 <- fake()
  expect_length(check_suite(f2$row, f2$root)$problems, 0L)
  expect_length(check_suite(f2$row, f2$root)$runs, 0L)
})

test_that("changed measuring code fails until the contract or the fingerprint is renewed", {
  f <- fake()
  write_lines(
    file.path(f$root, "t", "scripts", "run.R"),
    c("contract <- \"c-v2\"", "x <- 3")
  )
  p <- check_suite(f$row, f$root)$problems
  expect_length(p, 1L)
  expect_match(p, "not the code of contract c-v2")
  # a contract the harness does not name
  row <- f$row
  row$contract <- "c-v3"
  expect_true(any(grepl(
    "appears in none of its measuring files",
    check_suite(row, f$root)$problems
  )))
})

test_that("results of an older contract, earlier result sets and odd names fail", {
  f <- fake()
  rd <- file.path(f$root, "t", "results", "s")
  manifest(file.path(rd, "20261029-214433_5.3.1_7b1cc48"), "c-v1")
  manifest(file.path(rd, "20261114-045716_8.0.0_24bbc02"), NA)
  manifest(file.path(rd, "20261130-010603_8.5.7_58427f0"), "c-v2")
  manifest(file.path(rd, "20261129-055652_8.5.7_58427f0"), "c-v2")
  manifest(file.path(rd, "newest"), "c-v2")
  p <- check_suite(f$row, f$root)$problems
  expect_true(any(grepl("5.3.1_7b1cc48 was measured under contract c-v1", p)))
  expect_true(any(grepl("(none in its manifest)", p, fixed = TRUE)))
  expect_true(any(grepl(
    "keeps earlier result sets beside the newest (20261130-010603)",
    p,
    fixed = TRUE
  )))
  expect_true(any(grepl("newest is not named", p, fixed = TRUE)))
})

test_that("current_runs stops on a broken rule and gives the newest set otherwise", {
  f <- fake()
  reg <- f$row[, c(
    "topic",
    "suite",
    "results",
    "contract",
    "harness",
    "fingerprint"
  )]
  utils::write.table(
    reg,
    file.path(f$root, "_shared", "harness.tsv"),
    sep = "\t",
    quote = FALSE,
    row.names = FALSE
  )
  rd <- file.path(f$root, "t", "results", "s")
  manifest(file.path(rd, "20261130-010603_8.5.7_bbbbbbb"), "c-v2")
  expect_equal(
    basename(current_runs("t/s", f$root)),
    "20261130-010603_8.5.7_bbbbbbb"
  )
  manifest(file.path(rd, "20261029-214433_5.3.1_7b1cc48"), "c-v1")
  expect_error(current_runs("t/s", f$root), "contract c-v1")
  expect_error(check_registry(f$root, ids = "t/nope"), "not in harness.tsv")
})

test_that("this repository keeps only results its rules allow", {
  root <- dirname(shared)
  skip_if_not(dir.exists(file.path(root, "viewer_performance")))
  res <- check_registry(root)
  problems <- unlist(lapply(res, function(r) {
    if (length(r$problems)) paste0(r$id, ": ", r$problems)
  }))
  expect_identical(problems, NULL, info = paste(problems, collapse = "\n"))
})

test_that("DIR/** covers files added below DIR, never caches or hidden files, and the shared code always counts", {
  f <- fake()
  td <- file.path(f$root, "t")
  write_lines(file.path(td, "scripts", "deep", "new.py"), "print(1)")
  write_lines(
    file.path(td, "scripts", "deep", "__pycache__", "new.cpython.pyc"),
    "x"
  )
  write_lines(file.path(td, "scripts", ".Rhistory"), "q()")
  write_lines(file.path(f$root, "_shared", "revision.R"), "rev <- 1")
  files <- names(harness_files(td, "scripts/** !scripts/plot.R"))
  expect_equal(
    files,
    c(
      "../_shared/measure/lib.R",
      "../_shared/revision.R",
      "scripts/deep/new.py",
      "scripts/run.R"
    )
  )
  # a change to the shared code changes every suite's fingerprint
  fp <- harness_fingerprint(td, "scripts/**")
  write_lines(file.path(f$root, "_shared", "revision.R"), "rev <- 2")
  expect_false(identical(harness_fingerprint(td, "scripts/**"), fp))
  expect_equal(
    names(harness_files(td, "scripts/run.R", shared = "")),
    "scripts/run.R"
  )
})

test_that("every topic is a measuring suite or listed as frozen or without measurements", {
  f <- fake()
  reg <- f$row[, c(
    "topic",
    "suite",
    "results",
    "contract",
    "harness",
    "fingerprint"
  )]
  utils::write.table(
    reg,
    file.path(f$root, "_shared", "harness.tsv"),
    sep = "\t",
    quote = FALSE,
    row.names = FALSE
  )
  others <- file.path(f$root, "_shared", "other_topics.tsv")
  write_lines(
    others,
    c("topic\tkind\twhy", "shots\tno measurements\tscreenshots")
  )
  dir.create(file.path(f$root, "shots", "results"), recursive = TRUE)
  expect_length(check_topics(f$root), 0L)
  # a new topic in neither list
  dir.create(file.path(f$root, "newtopic"))
  expect_match(
    check_topics(f$root),
    "neither harness.tsv nor other_topics.tsv: newtopic"
  )
  unlink(file.path(f$root, "newtopic"), recursive = TRUE)
  # a timing table in a topic that keeps no measurements
  write_lines(
    file.path(f$root, "shots", "results", "viewer_timings.csv"),
    "step,seconds"
  )
  expect_match(check_topics(f$root), "keeps no measurements")
  unlink(file.path(f$root, "shots", "results", "viewer_timings.csv"))
  # a kind that is not one of the two, a topic in both lists
  write_lines(
    others,
    c("topic\tkind\twhy", "shots\tmaybe\tx", "t\tfrozen\ty")
  )
  p <- check_topics(f$root)
  expect_true(any(grepl("kind must be", p)))
  expect_true(any(grepl("at once: t", p)))
})

test_that("this repository lists every topic once", {
  root <- dirname(shared)
  skip_if_not(dir.exists(file.path(root, "viewer_performance")))
  p <- check_topics(root)
  expect_identical(p, character(), info = paste(p, collapse = "\n"))
})
