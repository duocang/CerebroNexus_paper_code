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

test_that("the shared colours: the newest revision takes the accent, earlier ones greys, oldest lightest", {
  expect_identical(revision_cols(1), ACCENT)
  cols <- revision_cols(3)
  expect_length(cols, 3)
  expect_identical(cols[[3]], ACCENT)
  lum <- colSums(grDevices::col2rgb(cols[1:2]))
  expect_gt(lum[[1]], lum[[2]])
  expect_false(ACCENT %in% c(TOOL_COLS, STATUS)) # the accent means CerebroNexus and nothing else
})

test_that("theme_clean puts the grid on the value axis and drops ticks", {
  expect_s3_class(theme_clean("y")$panel.grid.major.y, "element_line")
  expect_s3_class(theme_clean("x")$panel.grid.major.x, "element_line")
  expect_s3_class(theme_clean("y")$axis.ticks, "element_blank")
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

test_that("check_figures.R passes a figure with no screenshots and one with a screenshot record in either format", {
  skip_if(
    !nzchar(Sys.which("pdfinfo")) || !nzchar(Sys.which("pdfimages")),
    "poppler is not installed"
  )
  run_check <- function(out) {
    system2(
      file.path(R.home("bin"), "Rscript"),
      c(shQuote(file.path(shared, "check_figures.R")), shQuote(out)),
      stdout = TRUE,
      stderr = TRUE
    )
  }
  passes <- function(out) {
    any(grepl("All figures pass", run_check(out), fixed = TRUE))
  }
  out <- tempfile("fig-")
  img <- array(stats::runif(1200 * 600 * 3), c(600, 1200, 3))
  p <- ggplot() +
    annotation_raster(img, 0, 1200, -600, 0, interpolate = FALSE) +
    coord_fixed(xlim = c(0, 1200), ylim = c(-600, 0), expand = FALSE) +
    theme_void()
  save_figure_to(out, "fig-toy", p, 42.5, width = SINGLE)
  expect_true(passes(out)) # no record
  ppi <- round(1200 / (SINGLE / 25.4))
  # a record that names its figure by its PDF and carries the pixel size
  utils::write.csv(
    data.frame(
      figure = "fig-toy",
      panel = "a",
      capture = "x",
      width_mm = SINGLE,
      height_mm = 42.5,
      px_w = 1200L,
      px_h = 600L,
      ppi = ppi,
      min_text_pt = 7,
      below_6pt = "",
      cut_text = ""
    ),
    file.path(out, "qa", "screenshot-qa.csv"),
    row.names = FALSE
  )
  expect_true(passes(out))
  # a record without pixel sizes (the builder_validation format): resolution and text size only
  utils::write.csv(
    data.frame(
      figure = "fig-toy",
      panel = "a",
      ppi = 400,
      min_text_pt = NA_real_,
      below_6pt = FALSE,
      cut_text = FALSE
    ),
    file.path(out, "qa", "screenshot-qa.csv"),
    row.names = FALSE
  )
  expect_true(passes(out))
  # a crop recorded below 300 ppi fails
  utils::write.csv(
    data.frame(
      figure = "fig-toy",
      panel = "a",
      ppi = 200,
      min_text_pt = 7,
      below_6pt = FALSE,
      cut_text = FALSE
    ),
    file.path(out, "qa", "screenshot-qa.csv"),
    row.names = FALSE
  )
  expect_false(passes(out))

  # a PDF embedding a non-Arial font (e.g. Courier / Times) is rejected by the Arial family rule
  out_bad <- tempfile("fig-non-arial-")
  dir.create(file.path(out_bad, "qa"), recursive = TRUE)
  p_bad <- ggplot(data.frame(x = 1:2, y = 1:2), aes(x, y)) +
    geom_point() +
    labs(x = "hello") +
    theme_classic(base_size = 7, base_family = "Times New Roman")
  ggsave(
    file.path(out_bad, "fig-bad-font.pdf"),
    p_bad,
    width = SINGLE,
    height = 50,
    units = "mm",
    device = cairo_pdf,
    bg = "white"
  )
  ggsave(
    file.path(out_bad, "qa", "fig-bad-font.svg"),
    p_bad,
    width = SINGLE,
    height = 50,
    units = "mm",
    device = svglite::svglite,
    bg = "white"
  )
  expect_false(passes(out_bad))
})
