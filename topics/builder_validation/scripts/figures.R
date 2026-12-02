#!/usr/bin/env Rscript
# Supplementary Figures S11 (background-image alignment under spatial transforms) and
# S12 (overview of every validation row), drawn from results/<latest_run>/ to the Genome Biology rules:
# 170 mm wide, Arial embedded (cairo_pdf), 7 pt text, 8 pt bold panel labels, lines >= 0.25 pt,
# Okabe-Ito colours, no titles or captions in the files. Nothing is rerun.
#
#   Rscript topics/builder_validation/scripts/figures.R [--run DIR] [--out DIR]
#   Rscript topics/_shared/check_figures.R topics/builder_validation/figures

options(warn = 1)
suppressPackageStartupMessages(library(patchwork))

here <- local({
  f <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(f)) {
    dirname(dirname(normalizePath(
      sub("^--file=", "", f[[1L]]),
      winslash = "/"
    )))
  } else {
    normalizePath("topics/builder_validation", winslash = "/")
  }
})
source(file.path(dirname(here), "_shared", "figure.R"))
source(file.path(dirname(here), "_shared", "revision.R"))

args <- commandArgs(trailingOnly = TRUE)
arg_val <- function(flag, default = "") {
  i <- match(flag, args)
  if (is.na(i)) default else args[[i + 1L]]
}
res <- arg_val("--run", "")
if (!nzchar(res)) {
  res <- latest_complete_run(
    file.path(here, "results"),
    "A_malformed_inputs.csv"
  )
}
out <- arg_val("--out", file.path(here, "figures"))
stopifnot(dir.exists(res))
message("builder_validation run: ", res)
read <- function(f) utils::read.csv(file.path(res, f), check.names = FALSE)

save_figure <- function(name, plot, height) {
  save_figure_to(out, name, plot, height)
}

# --- S11 a: residual per setting ------------------------------------------------
NOT_IN_VIEW <- 3e4
residuals <- function(file, dataset, in_view) {
  p <- file.path(res, file)
  if (!file.exists(p)) {
    return(data.frame(
      dataset = character(),
      case = character(),
      page = character(),
      residual = numeric()
    ))
  }
  d <- read(file)
  if (!all(c(in_view, "max_residual_image_px") %in% names(d))) {
    message("note: skipping ", file, " (no measured residuals in this run)")
    return(data.frame(
      dataset = character(),
      case = character(),
      page = character(),
      residual = numeric()
    ))
  }
  d <- d[!is.na(d[[in_view]]), , drop = FALSE]
  data.frame(
    dataset = dataset,
    case = d$case,
    page = c(linked = "Linked views", spatial = "Spatial page")[d$page],
    residual = ifelse(d[[in_view]] > 0, d$max_residual_image_px, NOT_IN_VIEW)
  )
}
s11 <- rbind(
  residuals("D_spatial_transforms.csv", "Synthetic landmarks", "discs_in_view"),
  residuals("D_visium_crop.csv", "Visium H&E crop", "discs_in_view"),
  residuals("D_multisection.csv", "Multi-section", "discs_in_view")
)
stopifnot(nrow(s11) > 0, !anyNA(s11$residual))
# The Visium fixture shown without its flip_y is an unaligned negative control (394 px), not an alignment setting; drop it.
s11 <- s11[
  !s11$case %in%
    c(
      "visium_crop_fixture_as_is_identity",
      "arrow_example_preset_rotation_28",
      "arrow_fixture_as_is_identity"
    ),
]
s11$case[
  s11$case == "visium_crop_example_as_configured"
] <- "visium_crop_example"
settings <- c(
  identity = "identity",
  translate = "translate",
  "scale_1.5" = "scale 1.5",
  "scale_0.6" = "scale 0.6",
  flip_x = "flip x",
  flip_y = "flip y",
  rotate_90 = "rotate 90",
  rotate_180 = "rotate 180",
  rotate_270 = "rotate 270",
  rotate_30 = "rotate 30",
  rotate_28 = "rotate 28",
  rotate_90_flip_x = "rotate 90 + flip x",
  combined = "combined",
  origin_rotate_90 = "origin: rotate 90",
  origin_rotate_30 = "origin: rotate 30",
  origin_rotate_90_flip_x = "origin: rotate 90 + flip x",
  origin_combined = "origin: combined",
  example = "example preset",
  section_a_1_fov_1 = "a_1: dx, flip y",
  section_a_2_fov_1 = "a_2: flip x, scale",
  section_b_1_fov_1 = "b_1: rotate 90, dy"
)
s11$setting <- settings[sub(
  "^(synthetic|visium_crop|multisection)_",
  "",
  s11$case
)]
stopifnot(!anyNA(s11$setting))
s11$setting <- factor(s11$setting, unique(unname(settings)))
present_ds <- intersect(
  c("Synthetic landmarks", "Visium H&E crop", "Multi-section"),
  unique(s11$dataset)
)
s11$dataset <- factor(s11$dataset, present_ds)

s11a <- ggplot(s11, aes(setting, residual)) +
  geom_hline(
    yintercept = 3,
    linetype = "22",
    linewidth = LINE,
    colour = LIMIT
  ) +
  geom_point(size = 1.6, colour = ACCENT) +
  facet_grid(page ~ dataset, scales = "free_x", space = "free_x") +
  scale_x_discrete(NULL) +
  scale_y_log10(
    NULL,
    breaks = c(0.1, 0.3, 1, 3),
    labels = c("0.1", "0.3", "1", "3"),
    limits = c(0.07, 4), # the 3 px tolerance and every residual, no more
    expand = c(0, 0)
  ) +
  labs(tag = "a", title = "Max residual (source-image px; dashed: 3 px)") +
  theme_gb() +
  theme_clean("y") +
  theme(
    panel.spacing.x = unit(2, "mm"),
    panel.spacing.y = unit(5, "mm"), # the two pages read as two panels, not one axis
    axis.text.x = element_text(
      angle = 50,
      hjust = 1,
      vjust = 1,
      colour = TICK_TEXT
    )
  )
stopifnot(max(s11$residual) < 4, min(s11$residual) > 0.07) # inside the axis

# --- S11 b: the Visium H&E crop on the Spatial page under four settings ---------
# Captures in D_captures/ are 1090 x 704 px (705 on Windows, one extra canvas row at
# the bottom); rows 1..28 hold the pane title bar, rows 29..704 hold the plot canvas
# with zero interface text inside the crop.
CROP <- list(x = 1:1090, y = 29:704)
capture <- function(case) {
  img <- png::readPNG(file.path(
    res,
    "D_captures",
    paste0("visium_crop_", case, "_spatial.png")
  ))
  stopifnot(dim(img)[1] %in% 704:705, dim(img)[2] == 1090)
  img[CROP$y, CROP$x, 1:3]
}
vcrop <- read("D_visium_crop.csv")
IMG_MM <- 40
image_plot <- function(case, label) {
  img <- capture(case)
  r <- vcrop$max_residual_image_px[
    vcrop$case == paste0("visium_crop_", case) & vcrop$page == "spatial"
  ]
  h <- dim(img)[1]
  w <- dim(img)[2]
  ggplot() +
    annotation_raster(
      img,
      xmin = 0,
      xmax = w,
      ymin = 0,
      ymax = h,
      interpolate = FALSE
    ) +
    annotate(
      "rect",
      xmin = 0,
      xmax = w,
      ymin = 0,
      ymax = h,
      fill = NA,
      colour = "grey80",
      linewidth = LINE
    ) +
    annotate(
      "text",
      x = 0,
      y = h + 14,
      label = sprintf("%s: %.2f px", label, r),
      hjust = 0,
      vjust = 0,
      size = TEXT_PT / .pt,
      family = FONT
    ) +
    coord_fixed(
      xlim = c(0, w),
      ylim = c(0, h + 65),
      expand = FALSE,
      clip = "off"
    ) +
    theme_void(base_family = FONT) +
    theme(plot.margin = margin(1, 1, 1, 1, "mm"))
}
panels <- c(
  identity = "identity",
  rotate_90 = "rotate 90",
  flip_x = "flip x",
  scale_0.6 = "scale 0.6"
)
bs <- Map(image_plot, names(panels), panels)
bs[[1]] <- bs[[1]] +
  labs(tag = "b") +
  theme(
    plot.tag = element_text(size = 8, face = "bold", family = FONT),
    plot.tag.position = c(0, 1)
  )

s11b <- wrap_plots(bs, nrow = 1)
# what the coloured discs and dots in b are ("5 H&E image landmarks, corners and centre; dots: Visium spots") goes in
# the caption, as every explanation does; the figure keeps the data
s11_fig <- wrap_plots(
  s11a,
  s11b,
  ncol = 1,
  heights = c(95, 42)
)
save_figure("figS11-builder-transforms", s11_fig, 148)

# Print size of the captures for check_figures.R (qa/screenshot-qa.csv).
shots <- data.frame(
  figure = "figS11-builder-transforms",
  panel = paste("b", panels),
  ppi = round(length(CROP$x) / (IMG_MM / 25.4)),
  min_text_pt = NA_real_,
  below_6pt = FALSE,
  cut_text = FALSE
)

# --- S12: overview of every validation row in the run --------------------------
# the outcome colours every figure uses (_shared/figure.R)
OUTCOME <- c(
  "Pass" = STATUS[["pass"]],
  "Explicit error (rejected or refused)" = STATUS[["refused"]],
  "Fail" = STATUS[["fail"]],
  "Info (no pass criterion)" = STATUS[["info"]]
)
pretty_id <- function(x) {
  x <- gsub("_", " ", x)
  x <- gsub("\\bna\\b", "NA", x)
  x <- gsub("\\bids\\b", "IDs", x)
  x <- gsub("\\brds\\b", ".rds", x)
  gsub("\\bh5ad\\b", ".h5ad", x)
}

cells <- list()
add <- function(experiment, row, status, part = "", n_parts = 1) {
  cells[[length(cells) + 1]] <<- data.frame(
    experiment = experiment,
    row = row,
    status = status,
    part = part,
    n_parts = n_parts,
    stringsAsFactors = FALSE
  )
}

# A: malformed inputs
d <- read("A_malformed_inputs.csv")
stopifnot(
  nrow(d) == 20,
  all(d$outcome %in% c("explicit error", "silent output"))
)
for (i in seq_len(nrow(d))) {
  add(
    "A",
    pretty_id(d$case[i]),
    if (d$outcome[i] == "explicit error") {
      "Explicit error (rejected or refused)"
    } else {
      "Pass"
    }
  )
}

# C and C-h5: publication faults and recovery
c_status <- function(d) {
  ok_release <- d$final_release %in%
    c("v1", "v2") &
    d$final_crb_readable %in% TRUE
  st <- ifelse(
    d$case == "C00_no_fault" & d$final_release == "v2",
    "Pass",
    ifelse(
      grepl("^recovered=TRUE", d$recover_result) & ok_release,
      "Pass",
      ifelse(
        grepl("^not needed", d$recover_result) &
          d$publish_v2_error != "" &
          (ok_release | grepl("^other", d$final_release)),
        "Explicit error (rejected or refused)",
        ifelse(
          grepl("^error: ", d$recover_result),
          "Explicit error (rejected or refused)",
          "Fail"
        )
      )
    )
  )
  stopifnot(!any(st == "Fail"))
  st
}
c_files <- c(C = "C_publish_faults.csv", "C-h5" = "F_publish_faults_h5.csv")
for (ex in names(c_files)) {
  d <- read(c_files[[ex]])
  d$status <- c_status(d)
  for (case in unique(d$case)) {
    r <- d[d$case == case, ]
    for (j in seq_len(nrow(r))) {
      add(ex, pretty_id(case), r$status[j], r$recovery_action[j], nrow(r))
    }
  }
}

# E: security / authorization boundary
e_labels <- c(
  E01 = "GET / without login",
  E02 = "private files by URL, traversal",
  E03 = "no data before login",
  E04 = "wrong password",
  E05 = "empty password",
  E06 = "empty username",
  E07 = "SQL-like username",
  E07b = "other account's password",
  E08 = "lockout after failed sign-ins",
  E09 = "right password (control)",
  E10 = "session data URLs, other client",
  E11 = "login token replayed",
  E12 = "logout ends the session",
  E13 = "inactivity timeout",
  E14 = "two concurrent sessions",
  E15 = "other App's account or token",
  E16 = "credentials database at rest",
  E17 = "database key not in App files",
  E18 = "no plaintext password in files",
  E19 = "no credentials in logs",
  E20 = "key file mode 0644",
  E21 = "wrong database key",
  E22 = "key file removed, no key",
  E23 = "key file is a symlink",
  E24 = "key file removed, key in env",
  E24b = "credentials database removed",
  E25 = "App without login"
)
d <- read("E_security.csv")
stopifnot(nrow(d) == 40)
d$id <- sub(" .*", "", d$test)
d$status <- c(
  pass = "Pass",
  fail = "Fail",
  info = "Info (no pass criterion)",
  "info (none)" = "Info (no pass criterion)"
)[d$result]
stopifnot(!anyNA(d$status), all(d$id %in% names(e_labels)))
for (id in unique(d$id)) {
  r <- d[d$id == id, ]
  for (j in seq_len(nrow(r))) {
    add("E", paste(id, e_labels[[id]]), r$status[j], r$app[j], nrow(r))
  }
}

# F1: cell selection
d <- read("F_selection.csv")
f1_labels <- c(
  complete = "complete set (180)",
  partial = "partial set (60)",
  zero = "empty set",
  one_section = "one section (30)",
  partial_reordered = "partial, reverse order",
  lower_case_id_only = "lower-case ID of a pair",
  upper_case_id_only = "upper-case ID of a pair",
  partial_plus_unknown = "partial + 3 unknown IDs",
  build = "repertoire IDs not cells (build)"
)
d$status <- ifelse(
  d$result == "pass",
  "Pass",
  ifelse(
    grepl("^partial", d$result),
    "Explicit error (rejected or refused)",
    "Fail"
  )
)
for (set in names(f1_labels)) {
  r <- d[d$set == set, ]
  stopifnot(nrow(r) > 0, length(unique(r$status)) == 1)
  add(
    "F1",
    sprintf(
      "%s, %d App%s",
      f1_labels[[set]],
      nrow(r),
      if (nrow(r) > 1) "s" else ""
    ),
    r$status[1]
  )
}

# F2: cross-view mapping
d <- read("F_mapping.csv")
for (v in unique(d$variant)) {
  r <- d[d$variant == v, ]
  lab <- sprintf("%s: %d sets x spaces", pretty_id(v), nrow(r))
  add("F2", lab, if (all(r$mapped_sets_equal)) "Pass" else "Fail")
}

# F3: sidecar faults
d <- read("F_hdf5_faults.csv")
stopifnot(nrow(d) == 12)
st <- ifelse(
  grepl("^fail", d$result),
  "Fail",
  ifelse(
    d$result == "pass" & grepl("^rejected", d$expected),
    "Explicit error (rejected or refused)",
    ifelse(d$result == "pass", "Pass", NA)
  )
)
stopifnot(!anyNA(st))
lab <- paste0(
  c(h5 = ".h5", immune_qs2 = ".immune.qs2")[d$sidecar],
  ": ",
  sub("level6", "level-6", pretty_id(d$case))
)
for (i in seq_len(nrow(d))) {
  add("F3", lab[i], st[i])
}

m <- do.call(rbind, cells)
m$status <- factor(m$status, names(OUTCOME))
# A cell holding two runs is split: restore | abort for C, Visium | PBMC App for E.
m$k <- ave(seq_len(nrow(m)), m$experiment, m$row, FUN = seq_along)
m$x <- 1 + ifelse(m$n_parts == 2, ifelse(m$k == 1, -0.22, 0.22), 0)
m$w <- ifelse(m$n_parts == 2, 0.42, 0.86)
print(table(m$experiment, m$status))
if (any(m$status == "Fail")) {
  print(m[m$status == "Fail", c("experiment", "row", "part")])
}

matrix_plot <- function(experiments) {
  d <- m[m$experiment %in% experiments, ]
  d$experiment <- factor(d$experiment, experiments)
  d$row <- factor(d$row, rev(unique(d$row[order(d$experiment)])))
  ggplot(d, aes(x, row, fill = status)) +
    geom_tile(
      aes(width = w),
      height = 0.8,
      colour = "white",
      linewidth = LINE,
      show.legend = TRUE
    ) +
    facet_grid(experiment ~ ., scales = "free_y", space = "free_y") +
    scale_x_continuous(
      NULL,
      breaks = NULL,
      limits = c(0.5, 1.5),
      expand = c(0, 0)
    ) +
    scale_y_discrete(NULL) +
    scale_fill_manual(
      NULL,
      values = OUTCOME,
      limits = levels(m$status),
      drop = FALSE
    ) +
    guides(
      fill = guide_legend(nrow = 1, override.aes = list(colour = NA))
    ) +
    theme_gb() +
    theme(
      axis.line = element_blank(),
      axis.ticks = element_blank(),
      strip.text.y = element_text(angle = 0, hjust = 0, face = "bold"),
      panel.spacing.y = unit(1.5, "mm"),
      legend.position = "bottom"
    )
}
s12 <- wrap_plots(
  matrix_plot(c("A", "C", "C-h5")),
  matrix_plot(c("E", "F1", "F2", "F3")),
  nrow = 1
) +
  plot_layout(guides = "collect") &
  theme(legend.position = "bottom", legend.margin = margin(0, 0, 0, 0))
save_figure("figS12-builder-validation-overview", s12, 200)

utils::write.csv(
  shots,
  file.path(out, "qa", "screenshot-qa.csv"),
  row.names = FALSE
)
