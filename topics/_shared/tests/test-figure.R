# The shared figure helpers: the constants follow the Genome Biology rules and save_figure_to writes the three files
# check_figures.R needs.
library(testthat)
shared <- if (file.exists(file.path(getwd(), "figure.R"))) {
  getwd()
} else if (file.exists(file.path(getwd(), "..", "figure.R"))) {
  normalizePath(file.path(getwd(), ".."))
} else {
  normalizePath(file.path(getwd(), "topics", "_shared"))
}
skip_if_not_installed("svglite")
skip_if_not_installed("ragg")
skip_if_not_installed("patchwork")
source(file.path(shared, "figure.R"))

test_that("the constants are the rules", {
  expect_identical(c(WIDTH, SINGLE, MAX_HEIGHT), c(170, 85, 225))
  expect_identical(c(TEXT_PT, TAG_PT, MIN_PT), c(7, 8, 6))
  expect_gte(LINE * .pt, 0.25)
})

test_that("theme_gb draws 7 pt text and 8 pt bold panel labels", {
  th <- theme_gb()
  expect_equal(th$axis.text$size, TEXT_PT)
  expect_equal(th$plot.tag$size, TAG_PT)
  expect_identical(th$plot.tag$face, "bold")
})

test_that("save_figure_to writes pdf, png and the qa svg, and refuses a figure that is too tall", {
  out <- tempfile("fig-")
  p <- ggplot(data.frame(x = 1:3, y = 1:3), aes(x, y)) +
    geom_point() +
    theme_gb()
  save_figure_to(out, "fig-test", p, 60)
  expect_true(all(file.exists(file.path(
    out,
    c("fig-test.pdf", "fig-test.png", "qa/fig-test.svg")
  ))))
  expect_error(save_figure_to(out, "fig-tall", p, MAX_HEIGHT + 1))
})
