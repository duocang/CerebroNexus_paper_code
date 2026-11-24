# app_export/scripts/compare.R names a difference only with at least 5 rounds, p <= 0.05 and a difference above the
# floor. Run from the root of this repository:
#   Rscript -e 'testthat::test_dir("topics/app_export/tests")'
library(testthat)
topic <- if (file.exists(file.path(getwd(), "scripts", "compare.R"))) {
  getwd()
} else if (file.exists(file.path(getwd(), "..", "scripts", "compare.R"))) {
  normalizePath(file.path(getwd(), ".."))
} else {
  normalizePath(file.path(getwd(), "topics", "app_export"))
}

fake_run <- function(factor, sha, rounds = 5L) {
  d <- tempfile("ae-run-")
  dir.create(d)
  raw <- data.frame(
    scenario = rep(c("example", "1m"), each = rounds),
    round = rep(seq_len(rounds), 2),
    first_s = rep(c(1, 10), each = rounds) *
      factor *
      rep(c(1, 1.1, 1, 1.2, 1, 1.1)[seq_len(rounds)], 2),
    repeat_s = rep(c(0.5, 5), each = rounds) * factor,
    wall_s = 5,
    cpu_s = 4,
    peak_mib = 300,
    out_files = 200,
    out_mib = 12,
    status = "ok",
    error = "",
    host_cpu_pct = 3,
    host_idle = TRUE
  )
  utils::write.table(
    raw,
    file.path(d, "raw.tsv"),
    sep = "\t",
    quote = FALSE,
    row.names = FALSE
  )
  writeLines(
    c("key\tvalue", paste0("sha\t", sha)),
    file.path(d, "manifest.tsv")
  )
  d
}
compare <- function(a, b) {
  system2(
    file.path(R.home("bin"), "Rscript"),
    c(
      shQuote(file.path(topic, "scripts", "compare.R")),
      shQuote(a),
      shQuote(b)
    ),
    stdout = TRUE,
    stderr = TRUE
  )
}

test_that("a faster revision is named, and one revision against itself is the noise", {
  out <- compare(fake_run(1, "aaa"), fake_run(0.5, "bbb"))
  expect_true(any(grepl("faster", out, fixed = TRUE)))
  same <- compare(fake_run(1, "aaa"), fake_run(1, "aaa"))
  expect_true(any(grepl("noise of the machine", same, fixed = TRUE)))
  expect_false(any(grepl("faster|slower", same)))
})

test_that("3 rounds are too few", {
  out <- compare(fake_run(1, "aaa", 3L), fake_run(0.5, "bbb", 3L))
  expect_true(any(grepl("too few rounds", out, fixed = TRUE)))
})
