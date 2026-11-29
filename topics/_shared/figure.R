# What every figure script of the paper shares: the Genome Biology rules as constants, the ggplot theme,
# automatic Windows-to-WSL Arial bridge, Rplots.pdf leak guard, the raster helper and the writer of a figure.
# Source it from a figure script; check_figures.R checks the files it writes.
#
#   170 mm (double column) or 85 mm (single column) wide, at most 225 mm high, drawn at final size;
#   vector PDF via cairo_pdf with Arial embedded and text kept as text; panel labels 8 pt bold upright; all other
#   text 7 pt, nothing under 6 pt; lines at least 0.25 pt; colour-blind-safe colours; legends inside the figure,
#   no title or caption in the file; a raster only inside a panel (point clouds), at 300 dpi.

# Prevent stray `Rplots.pdf` files when grid / patchwork / cowplot measure grobs in non-interactive Rscript sessions.
if (!interactive() && grDevices::dev.cur() == 1L) {
  grDevices::pdfFonts(Arial = grDevices::pdfFonts()$Helvetica)
  grDevices::pdf(NULL)
}

# Bridge Windows Arial into WSL / Linux fontconfig + systemfonts automatically when system Arial is absent.
ensure_arial_font <- function() {
  if (.Platform$OS.type != "windows") {
    fc_has <- tryCatch(
      any(grepl(
        "arial",
        system2("fc-list", stdout = TRUE, stderr = FALSE),
        ignore.case = TRUE
      )),
      error = function(e) TRUE
    )
    if (!isTRUE(fc_has)) {
      cand_dirs <- c(
        Sys.getenv("ARIAL_DIR", ""),
        "/mnt/c/Windows/Fonts",
        "/usr/share/fonts/truetype/msttcorefonts",
        "/usr/share/fonts/msttcore-fonts",
        "/Library/Fonts"
      )
      cand_dirs <- cand_dirs[nzchar(cand_dirs) & dir.exists(cand_dirs)]
      for (d in cand_dirs) {
        ttfs <- list.files(
          d,
          pattern = "^arial.*\\.ttf$",
          ignore.case = TRUE,
          full.names = TRUE
        )
        if (length(ttfs)) {
          cache_dir <- file.path(
            Sys.getenv(
              "XDG_CACHE_HOME",
              file.path(Sys.getenv("HOME"), ".cache")
            ),
            "cerebronexus-fonts"
          )
          dir.create(
            file.path(cache_dir, "cache"),
            recursive = TRUE,
            showWarnings = FALSE
          )
          file.copy(ttfs, cache_dir, overwrite = FALSE)
          conf <- file.path(cache_dir, "fonts.conf")
          writeLines(
            sprintf(
              '<?xml version="1.0"?><fontconfig><include ignore_missing="yes">/etc/fonts/fonts.conf</include><dir>%s</dir><cachedir>%s</cachedir></fontconfig>',
              cache_dir,
              file.path(cache_dir, "cache")
            ),
            conf
          )
          Sys.setenv(FONTCONFIG_FILE = conf)
          break
        }
      }
    }
  }
  if (requireNamespace("systemfonts", quietly = TRUE)) {
    fams <- unique(systemfonts::system_fonts()$family)
    if (!("Arial" %in% fams)) {
      stop(
        "Arial font is not available to R/systemfonts; install Arial or set ARIAL_DIR.",
        call. = FALSE
      )
    }
  }
  invisible("Arial")
}
ensure_arial_font()

suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork) # the `&` that puts the panel-label theme on every panel
})

WIDTH <- 170 # mm, double column
SINGLE <- 85 # mm, single column
MAX_HEIGHT <- 225 # mm
FONT <- "Arial"
TEXT_PT <- 7
TAG_PT <- 8
MIN_PT <- 6
LINE <- 0.5 / .pt # 0.5 pt in ggplot linewidth units (mm)
TXT <- TEXT_PT / .pt # geom_text size for 7 pt

OKABE_ITO <- c(
  orange = "#E69F00",
  sky = "#56B4E9",
  green = "#009E73",
  yellow = "#F0E442",
  blue = "#0072B2",
  vermilion = "#D55E00",
  purple = "#CC79A7",
  grey = "#7F7F7F"
)

# ---- the look every figure shares --------------------------------------------------------------------------
# Colours. CerebroNexus (or the newest revision of it) is the one warm accent; the other viewers take cool
# colour-blind-safe colours (Paul Tol, muted), each with its own shape so the figure also reads in grey; earlier
# revisions are greys from light (oldest) to darker; an outcome has one colour in every figure; heat maps run in one
# hue, dark = better.
ACCENT <- "#D55E00" # CerebroNexus, the newest revision
ACCENT_LIGHT <- "#E8915C" # a second CerebroNexus variant (embedded storage, with login), drawn dashed or open
TOOL_COLS <- c(
  ShinyCell = "#117733",
  iSEE = "#332288",
  cellxgene = "#44AA99",
  Vitessce = "#AA4499"
)
older_greys <- function(n) {
  if (n > 0L) {
    grDevices::colorRampPalette(c("#C2C2C2", "#7F7F7F"))(n)
  } else {
    character()
  }
}
revision_cols <- function(n) c(older_greys(n - 1L), ACCENT) # oldest first, newest last
STATUS <- c(
  pass = "#009E73",
  refused = "#56B4E9", # an explicit error or refusal: the expected outcome of a fault
  manual = "#E69F00",
  fail = "#882255",
  info = "#BDBDBD", # recorded, no pass criterion
  absent = "#D9D9D9"
)
SEQ_BLUES <- c("#08306B", "#2171B5", "#6BAED6", "#C6DBEF", "#EEF4FA") # best (dark) to worst (light)
GRID <- "grey90" # grid lines, along the value axis only
LIMIT <- "grey60" # a reference line (a time limit, a tolerance), dashed and named at its end
TICK_TEXT <- "grey30"
BAND <- "#F3F3F3" # every other group of rows in a long list

# Style over theme_gb(): no ticks; the value axis has light grid lines and no axis line, the other axis keeps its
# baseline; tick labels in dark grey (the data carry the contrast); the measure is named above the panel, left-aligned
# (`labs(title = ...)`), instead of along a turned axis title.
theme_clean <- function(value_axis = c("y", "x")) {
  value_axis <- match.arg(value_axis)
  grid <- element_line(colour = GRID, linewidth = LINE)
  t <- theme(
    axis.ticks = element_blank(),
    axis.text = element_text(colour = TICK_TEXT),
    plot.title = element_text(
      size = TEXT_PT,
      face = "bold",
      hjust = 0,
      margin = margin(b = 3)
    ),
    plot.title.position = "panel"
  )
  if (value_axis == "y") {
    t + theme(axis.line.y = element_blank(), panel.grid.major.y = grid)
  } else {
    t +
      theme(
        axis.line.y = element_blank(),
        panel.grid.major.x = grid,
        axis.text.y = element_text(colour = "black")
      )
  }
}

theme_gb <- function() {
  theme_classic(base_size = TEXT_PT, base_family = FONT) +
    theme(
      text = element_text(size = TEXT_PT, colour = "black", family = FONT),
      axis.text = element_text(size = TEXT_PT, colour = "black", family = FONT),
      axis.title = element_text(size = TEXT_PT, family = FONT),
      legend.text = element_text(size = TEXT_PT, family = FONT),
      legend.title = element_text(size = TEXT_PT, family = FONT),
      strip.text = element_text(size = TEXT_PT, family = FONT),
      strip.background = element_blank(),
      axis.line = element_line(linewidth = LINE),
      axis.ticks = element_line(linewidth = LINE),
      axis.ticks.length = unit(1, "mm"),
      legend.key.size = unit(3, "mm"),
      legend.background = element_blank(),
      plot.margin = margin(1, 1, 1, 1, "mm"),
      plot.tag = element_text(size = TAG_PT, face = "bold", family = FONT),
      plot.tag.position = c(0, 1),
      plot.tag.location = "plot"
    )
}

# Embeddings: axis lines kept, coordinates themselves carry no meaning.
theme_embedding <- function() {
  theme_gb() + theme(axis.text = element_blank(), axis.ticks = element_blank())
}

# Point clouds are the only raster parts of a PDF, at 300 dpi.
raster_points <- function(...) ggrastr::rasterise(geom_point(...), dpi = 300)

# Writes `out/<name>.pdf` (cairo_pdf, fonts embedded), `out/<name>.png` (300 dpi) and `out/qa/<name>.svg` (the copy
# check_figures.R reads text sizes and stroke widths from, in pt). `height` in mm.
save_figure_to <- function(out, name, plot, height, width = WIDTH) {
  stopifnot(height <= MAX_HEIGHT)
  plot <- plot &
    theme(plot.tag = element_text(size = TAG_PT, face = "bold", family = FONT))
  dir.create(file.path(out, "qa"), recursive = TRUE, showWarnings = FALSE)
  ggsave(
    file.path(out, paste0(name, ".pdf")),
    plot,
    width = width,
    height = height,
    units = "mm",
    device = cairo_pdf,
    bg = "white"
  )
  ggsave(
    file.path(out, "qa", paste0(name, ".svg")),
    plot,
    width = width,
    height = height,
    units = "mm",
    device = svglite::svglite,
    bg = "white"
  )
  ggsave(
    file.path(out, paste0(name, ".png")),
    plot,
    width = width,
    height = height,
    units = "mm",
    dpi = 300,
    device = ragg::agg_png,
    bg = "white"
  )
  message("Saved ", name, " (", width, " x ", round(height, 1), " mm)")
}
