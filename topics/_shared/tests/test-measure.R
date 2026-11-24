# The statistics every measurement topic shares: the verdict and the long-format comparison.
library(testthat)
shared <- if (dir.exists(file.path(getwd(), "measure"))) {
  getwd()
} else if (dir.exists(file.path(getwd(), "..", "measure"))) {
  normalizePath(file.path(getwd(), ".."))
} else {
  normalizePath(file.path(getwd(), "topics", "_shared"))
}
for (f in c("cli.R", "lib.R", "proc.R")) {
  source(file.path(shared, "measure", f))
}

test_that("rank_sum_p is exact and its smallest value follows the round counts", {
  expect_equal(rank_sum_p(1:5, 6:10), 2 / choose(10, 5))
  expect_equal(rank_sum_min_p(3, 3), 0.1)
  expect_equal(rank_sum_min_p(5, 5), 2 / 252)
  expect_true(is.na(rank_sum_p(numeric(), 1:3)))
})

test_that("decide needs enough rounds, a small p and a difference above the floor", {
  expect_equal(decide(c(1, 2, 3), c(4, 5, 6), 1)$change, "too few rounds")
  expect_equal(decide(1:5, 11:15, 1)$change, "slower")
  expect_equal(decide(11:15, 1:5, 1)$change, "faster")
  expect_equal(decide(1:5, 11:15, 20)$change, "not resolved")
  expect_equal(
    decide(c(1, 5, 2, 4, 3), c(3, 1, 5, 2, 4), 0)$change,
    "not resolved"
  )
  expect_equal(decide(numeric(), 1:5, 0)$change, "-")
})

test_that("compare_long compares every key and ignores missing values", {
  a <- data.frame(
    dataset = rep(c("x", "y"), each = 5),
    round = rep(1:5, 2),
    value = c(10, 11, 10, 12, 10, 100, 101, 99, 100, NA)
  )
  b <- a
  b$value <- b$value * c(rep(2, 5), rep(1, 5))
  cmp <- compare_long(a, b, by = "dataset", floor_share = 0.03)
  expect_equal(nrow(cmp), 2L)
  x <- cmp[cmp$dataset == "x", ]
  expect_equal(x$change, "slower")
  expect_equal(x$delta_pct, 100)
  y <- cmp[cmp$dataset == "y", ]
  expect_equal(y$change, "not resolved")
  expect_equal(y$n_a, 4L)
  # one revision against itself is the noise: nothing resolves
  same <- compare_long(a, a, by = "dataset")
  expect_true(all(same$change == "not resolved"))
})

test_that("the idle gate runs with its defaults and reports the machine", {
  g <- wait_host_idle(max_s = 2)
  expect_named(g, c("waited_s", "cpu_pct", "idle"))
  expect_gt(quiet_need_s, 0)
})

test_that("machine_facts gives a number for the memory", {
  m <- machine_facts()
  expect_true(is.numeric(m$mem_total_mib) || is.character(m$mem_total_mib))
  expect_false(is.na(suppressWarnings(as.numeric(m$mem_total_mib))))
})

test_that("a message with line breaks stays in one cell, and a quote survives read_tsv", {
  expect_identical(one_line("a\nb\r\nc\td"), "a b c d")
  f <- tempfile(fileext = ".tsv")
  writeLines(
    c("round\terror", paste0("1\t", one_line("bad \"x\"\nsecond line"))),
    f
  )
  d <- read_tsv(f)
  expect_equal(nrow(d), 1L)
  expect_identical(d$error, "bad \"x\" second line")
})
