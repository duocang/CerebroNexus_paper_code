#!/usr/bin/env Rscript
# Three figures of the tool comparison, Genome Biology artwork rules (170 mm wide, at most 225 mm tall, Arial 7 pt text,
# panel labels 8 pt bold, lines >= 0.25 pt, Okabe-Ito colours, no title, vector PDF with embedded fonts, PNG preview):
#
#   figures/fig-tool-timing.pdf      what a run of bench.py measured: where each viewer stands (a), how start, colouring
#                                    by a gene, memory and build time grow with the number of cells (b-g)
#   figures/fig-tool-capability.pdf  what each viewer does with the data it is given (Task 1) and how well its selections
#                                    can be taken out of it (Task 2), drawn from results/capability/<latest>/
#   figures/fig-tool-deploy.pdf      Supplementary Figure S13 (Task 4): build and start-to-view times (a) and deployment
#                                    properties (login, HTTP data exposure, state restore, killed update; b), drawn from
#                                    results/deploy/<latest>/
#
#   Rscript plot.R [TIMING_RUN_DIR] [--cap-dir DIR] [--deploy-dir DIR] [--out DIR] [--only capability|timing|deploy]
options(warn = 1)
suppressPackageStartupMessages({
  library(ggplot2)
  library(patchwork)
  library(ggrepel)
  library(ggbeeswarm)
})
args <- commandArgs(trailingOnly = TRUE)
here <- dirname(dirname(normalizePath(
  sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[[1L]]),
  winslash = "/"
))) # the topic folder
source(file.path(dirname(here), "_shared", "figure.R")) # constants, save_figure_to
source(file.path(dirname(here), "_shared", "revision.R")) # latest_complete_run

arg_val <- function(flag, default = "") {
  i <- match(flag, args)
  if (is.na(i)) default else args[[i + 1L]]
}
only <- arg_val("--only", "")
out_dir <- arg_val("--out", file.path(here, "figures"))
cap_dir <- arg_val("--cap-dir", "")
deploy_dir <- arg_val("--deploy-dir", "")

flag_tokens <- character()
for (fl in c("--out", "--only", "--cap-dir", "--deploy-dir")) {
  i <- match(fl, args)
  if (!is.na(i)) flag_tokens <- c(flag_tokens, fl, args[[i + 1L]])
}
pos <- setdiff(args, flag_tokens)

dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
family <- FONT
qa_dir <- Sys.getenv("NATURE_FIGURE_DIR", "") # the nature-figure skill folder: if set, the alignment gate runs on every figure

# ---------------------------------------------------------------------------------------------- shared look
tools <- c(
  cerebronexus_h5 = "CerebroNexus (HDF5)",
  cerebronexus_embedded = "CerebroNexus (embedded)",
  shinycell = "ShinyCell",
  isee = "iSEE",
  cellxgene = "cellxgene",
  vitessce = "Vitessce"
)
cols <- c(
  "CerebroNexus (HDF5)" = "#D55E00",
  "CerebroNexus (embedded)" = "#E69F00",
  "ShinyCell" = "#009E73",
  "iSEE" = "#56B4E9",
  "cellxgene" = "#7F7F7F",
  "Vitessce" = "#CC79A7"
)
shapes <- c(
  "CerebroNexus (HDF5)" = 16,
  "CerebroNexus (embedded)" = 1,
  "ShinyCell" = 17,
  "iSEE" = 15,
  "cellxgene" = 18,
  "Vitessce" = 6
)
sh <- function(x) x # one name for a tool everywhere in the figure
lab <- function(x) factor(tools[x], levels = tools)
is_cnx <- function(x) grepl("^CerebroNexus", x)
SZ <- 7 / ggplot2::.pt # a 7 pt text in geom_text units
fmt_cells <- function(x) {
  ifelse(
    x >= 1e6,
    paste0(round(x / 1e6, 1), "M"),
    ifelse(x >= 1e3, paste0(x / 1e3, "k"), x)
  )
}
fmt_num <- function(x) format(x, scientific = FALSE, drop0trailing = TRUE)

theme_plot <- theme_classic(base_size = 7, base_family = family) +
  theme(
    text = element_text(size = 7, family = family),
    axis.text = element_text(size = 7, colour = "black"),
    axis.title = element_text(size = 7),
    axis.line = element_line(linewidth = 0.25),
    axis.ticks = element_line(linewidth = 0.25),
    axis.ticks.length = unit(1.5, "pt"),
    legend.position = "none",
    plot.margin = margin(1, 3, 1, 1),
    panel.grid = element_blank(),
    plot.tag = element_text(size = 8, face = "bold", family = family),
    plot.tag.position = c(0, 1),
    strip.background = element_blank(),
    strip.text = element_text(size = 7),
    plot.background = element_rect(fill = "white", colour = NA),
    panel.background = element_rect(fill = "white", colour = NA),
    legend.background = element_blank(),
    legend.key = element_blank()
  )
theme_tile <- theme_plot +
  theme(axis.line = element_blank(), axis.ticks = element_blank())

export_fig <- function(fig, name, w_mm, h_mm, align = NULL, align_h_mm = h_mm) {
  stopifnot(w_mm <= 170.5, h_mm <= 225)
  pdf <- file.path(out_dir, paste0(name, ".pdf"))
  w <- w_mm / 25.4
  h <- h_mm / 25.4
  a <- if (is.null(align)) fig else align
  if (nzchar(qa_dir) && inherits(a, "patchwork")) {
    # panel alignment gate of the nature-figure skill, on the aligned panels
    source(file.path(qa_dir, "scripts", "panel_alignment.R"))
    grDevices::pdfFonts(Arial = grDevices::pdfFonts()$Helvetica) # the skill measures on a plain pdf() device: Helvetica has Arial's metrics
    tryCatch(
      require_patchwork_panel_alignment(
        a,
        manifest_path = file.path(
          out_dir,
          paste0(name, ".alignment-layout.json")
        ),
        report_path = file.path(out_dir, paste0(name, ".alignment.json")),
        width_in = w,
        height_in = align_h_mm / 25.4,
        audit_script = file.path(qa_dir, "scripts", "audit_panel_alignment.py"),
        strict = TRUE
      ),
      error = function(e) {
        message("alignment gate not auditable here: ", conditionMessage(e))
      }
    )
  }
  save_figure_to(out_dir, name, fig, h_mm, width = w_mm)
  message("wrote ", pdf, " (", round(w_mm), " x ", round(h_mm), " mm)")
}

# =============================================================================================== capability figure
# a and b are two blocks (a thin rule between them, no background) in one coordinate system, so that they share their rows; one unit is one column of a.
derive_capability <- function(task1_csv, ord) {
  d <- utils::read.csv(task1_csv, stringsAsFactors = FALSE, check.names = FALSE)
  worst <- function(x) {
    x <- x[x != "n/a"]
    for (g in c("error", "absent", "manual")) {
      if (g %in% x) return(g)
    }
    "auto"
  }
  do.call(
    rbind,
    lapply(ord, function(tool) {
      t <- d[d$tool == tool, ]
      i13 <- t[t$dataset %in% c("I1", "I2", "I3"), ]
      stopifnot(all(i13$import_status == "ok"))
      grade <- c(
        Import = if (
          any(tolower(as.character(i13$default_route_failed)) == "true")
        ) {
          "manual"
        } else {
          "auto"
        },
        Embeddings = worst(i13$grade_embedding),
        Clusters = worst(i13$grade_clustering),
        `TCR view` = t$grade_tcr_clonotype_view[t$dataset == "I2"],
        `TCR column` = t$grade_tcr_column[t$dataset == "I2"],
        Spatial = t$grade_spatial_coordinates[t$dataset == "I3"],
        `Tissue image` = t$grade_tissue_image[t$dataset == "I3"],
        `Duplicate names` = t$i4_behaviour[t$dataset == "I4"]
      )
      data.frame(
        tool = tool,
        feature = names(grade),
        grade = unname(grade),
        stringsAsFactors = FALSE
      )
    })
  )
}

derive_selection <- function(task2_csv, ord) {
  d <- utils::read.csv(task2_csv, stringsAsFactors = FALSE, check.names = FALSE)
  d$route_short <- ifelse(
    grepl("^attribute", d$route),
    "Attribute",
    ifelse(
      grepl("lasso", d$route),
      "Lasso",
      ifelse(grepl("box (brush|select)", d$route), "Box", NA_character_)
    )
  )
  ok_rows <- d[d$result == "ok" & !is.na(d$route_short), ]
  grid <- expand.grid(
    route = c("Attribute", "Lasso", "Box"),
    set = c("S1", "S2"),
    tool = ord,
    stringsAsFactors = FALSE
  )[, c("tool", "set", "route")]
  key_grid <- paste(grid$tool, grid$set, grid$route, sep = "|")
  key_ok <- paste(ok_rows$tool, ok_rows$set, ok_rows$route_short, sep = "|")
  idx <- match(key_grid, key_ok)
  grid$jaccard <- ifelse(
    is.na(idx),
    NA_real_,
    as.numeric(ok_rows$jaccard_median[idx])
  )
  grid
}

if (only %in% c("", "capability")) {
  cdir <- if (nzchar(cap_dir)) {
    cap_dir
  } else {
    latest_complete_run(
      file.path(here, "results", "capability"),
      "task1_summary.csv"
    )
  }
  message("capability run: ", cdir)
  ord <- c("CerebroNexus", "ShinyCell", "iSEE", "cellxgene", "Vitessce")
  cap <- derive_capability(file.path(cdir, "task1_summary.csv"), ord)
  sel <- derive_selection(file.path(cdir, "task2_summary.csv"), ord)
  feat <- unique(cap$feature)
  nr <- length(ord)
  nf <- length(feat)
  wrap <- c(
    Embeddings = "Embed-\ndings",
    `TCR view` = "TCR\nview",
    `TCR column` = "TCR\ncolumn",
    `Tissue image` = "Tissue\nimage",
    `Duplicate names` = "Duplicate\nnames"
  )
  pitch <- 1.34
  fx <- c(pitch * 1:7, pitch * 7 + 1.3) # column positions of a; the last (duplicate names) is another kind of thing: a gap before it
  cap$c <- fx[match(cap$feature, feat)]
  cap$y <- nr + 1 - match(cap$tool, ord)
  disc <- function(cx, cy, r, from = 0, to = 2 * pi, n = 40) {
    t <- seq(from, to, length.out = n)
    data.frame(x = c(cx, cx + r * cos(t)), y = c(cy, cy + r * sin(t)))
  }
  R0 <- 0.34
  polys <- function(d, from, to, tag) {
    do.call(
      rbind,
      lapply(seq_len(nrow(d)), function(i) {
        cbind(disc(d$c[i], d$y[i], R0, from, to), id = paste(tag, i))
      })
    )
  }
  full <- polys(cap[cap$grade == "auto", ], 0, 2 * pi, "f")
  half <- polys(cap[cap$grade == "manual", ], -pi / 2, pi / 2, "h")
  ring <- do.call(
    rbind,
    lapply(which(cap$grade %in% c("manual", "absent")), function(i) {
      cbind(
        disc(cap$c[i], cap$y[i], R0)[-1, ],
        id = paste("r", i),
        kind = cap$grade[i]
      )
    })
  )
  dup <- cap[cap$grade %in% c("rejected", "silent"), ]
  score <- data.frame(
    y = nr:1,
    n = vapply(
      ord,
      function(t) {
        sum(
          cap$grade[cap$tool == t & cap$feature != "Duplicate names"] == "auto"
        )
      },
      0
    )
  )
  xs <- pitch * 7 + 2.2
  bar <- 0.2 # the score bars start at xs, 0.2 columns per feature
  a0 <- 0.35
  a1 <- xs + 2.6 # the grey block of a
  b0 <- a1 + 0.6
  x0 <- b0 + 0.6
  tw <- 0.98 # the block of b; its tiles are tw apart
  sx <- x0 + tw * c(0, 1, 2, 3.45, 4.45, 5.45) # S1: attribute, lasso, box; a gap; S2 the same
  b1 <- sx[6] + 0.6
  sel$col <- sx[
    (sel$set == "S2") * 3 + match(sel$route, c("Attribute", "Lasso", "Box"))
  ]
  sel$y <- nr + 1 - match(sel$tool, ord)
  sel$txt <- ifelse(is.na(sel$jaccard), "", sprintf("%.2f", sel$jaccard))
  sel$dark <- !is.na(sel$jaccard) & sel$jaccard < 0.45
  yb <- -0.8
  yt <- nr + 1.3 # the grey blocks span the column labels below and the headers above
  blocks <- data.frame(x0 = c(a0, b0), x1 = c(a1, b1))
  bands <- data.frame(x0 = c(a0, b0) + 0.1, x1 = c(a1, b1) - 0.1)
  # the key under the blocks, drawn with the same symbols
  ky <- -1.7
  keyx <- c(0.6, 3.6, 7.3, 13.5, 16.3)
  kf <- cbind(disc(keyx[1], ky, R0), id = "k1")
  kh <- cbind(disc(keyx[2], ky, R0, -pi / 2, pi / 2), id = "k2")
  kr <- rbind(
    cbind(disc(keyx[2], ky, R0)[-1, ], id = "k2", kind = "manual"),
    cbind(disc(keyx[3], ky, R0)[-1, ], id = "k3", kind = "absent")
  )
  kd <- data.frame(x = keyx[4:5], y = ky)
  kt <- data.frame(
    x = c(keyx + 0.5, 10.1),
    y = ky,
    lab = c(
      "default call",
      "extra step or code",
      "not offered",
      "refused",
      "kept, no warning",
      "Duplicate names:"
    )
  )
  hdr <- data.frame(
    x = fx,
    y = 0.35,
    lab = unname(ifelse(feat %in% names(wrap), wrap[feat], feat))
  )
  sh_hdr <- data.frame(
    x = sx,
    y = 0.35,
    lab = rep(c("Attr.", "Lasso", "Box"), 2)
  )
  g1 <- ggplot() +
    annotate(
      "segment",
      x = (a1 + b0) / 2,
      xend = (a1 + b0) / 2,
      y = yb,
      yend = yt,
      linewidth = 0.25,
      colour = "grey55"
    ) +
    geom_polygon(
      data = full,
      aes(x, y, group = id),
      fill = "#009E73",
      colour = NA
    ) +
    geom_polygon(
      data = half,
      aes(x, y, group = id),
      fill = "#E69F00",
      colour = NA
    ) +
    geom_polygon(
      data = ring,
      aes(x, y, group = id, colour = kind),
      fill = NA,
      linewidth = 0.3
    ) +
    geom_point(
      data = dup[dup$grade == "rejected", ],
      aes(c, y),
      shape = 23,
      fill = "#0072B2",
      colour = "white",
      size = 2.0,
      stroke = 0.25
    ) +
    geom_point(
      data = dup[dup$grade == "silent", ],
      aes(c, y),
      shape = 25,
      fill = "#D55E00",
      colour = "white",
      size = 2.0,
      stroke = 0.25
    ) +
    geom_segment(
      data = score,
      aes(x = xs, xend = xs + n * bar, y = y, yend = y),
      linewidth = 2.4,
      colour = "#009E73",
      lineend = "butt"
    ) +
    geom_text(
      data = score,
      aes(x = xs + n * bar + 0.1, y = y, label = n),
      size = SZ,
      family = family,
      hjust = 0
    ) +
    geom_tile(
      data = sel,
      aes(col, y, fill = jaccard),
      width = tw - 0.06,
      height = 0.94,
      colour = NA
    ) +
    geom_text(
      data = sel[!is.na(sel$jaccard), ],
      aes(col, y, label = txt, colour = dark),
      size = SZ,
      family = family
    ) +
    geom_text(
      data = sel[is.na(sel$jaccard), ],
      aes(col, y),
      label = "–",
      colour = "#8C8C8C",
      size = SZ,
      family = family
    ) +
    geom_polygon(
      data = kf,
      aes(x, y, group = id),
      fill = "#009E73",
      colour = NA
    ) +
    geom_polygon(
      data = kh,
      aes(x, y, group = id),
      fill = "#E69F00",
      colour = NA
    ) +
    geom_polygon(
      data = kr,
      aes(x, y, group = id, colour = kind),
      fill = NA,
      linewidth = 0.3
    ) +
    geom_point(
      data = kd[1, ],
      aes(x, y),
      shape = 23,
      fill = "#0072B2",
      colour = "white",
      size = 2.0,
      stroke = 0.25
    ) +
    geom_point(
      data = kd[2, ],
      aes(x, y),
      shape = 25,
      fill = "#D55E00",
      colour = "white",
      size = 2.0,
      stroke = 0.25
    ) +
    geom_text(
      data = kt,
      aes(x, y, label = lab),
      size = SZ,
      family = family,
      hjust = 0
    ) +
    geom_text(
      data = hdr,
      aes(x, y, label = lab),
      size = SZ,
      family = family,
      hjust = 0.5,
      vjust = 1,
      lineheight = 0.9
    ) +
    geom_text(
      data = sh_hdr,
      aes(x, y, label = lab),
      size = SZ,
      family = family,
      hjust = 0.5,
      vjust = 1
    ) +
    annotate(
      "text",
      x = xs,
      y = nr + 0.6,
      label = "Features offered\nby the default call",
      size = SZ,
      family = family,
      hjust = 0,
      vjust = 0,
      lineheight = 0.9
    ) +
    annotate(
      "text",
      x = sx[c(2, 5)],
      y = nr + 0.6,
      label = c("S1: B cells (342)", "S2: top clone (11)"),
      size = SZ,
      family = family,
      fontface = "bold",
      vjust = 0
    ) +
    annotate(
      "text",
      x = c(a0, b0),
      y = yt + 0.25,
      label = c("a", "b"),
      size = 8 / ggplot2::.pt,
      family = family,
      fontface = "bold",
      hjust = 0,
      vjust = 0
    ) +
    scale_colour_manual(
      values = c(
        manual = "#E69F00",
        absent = "#B0B0B0",
        `TRUE` = "black",
        `FALSE` = "white"
      ),
      guide = "none"
    ) +
    scale_fill_gradientn(
      colours = c("#F6E8C3", "#DFC27D", "#80CDC1", "#35978F", "#01665E"),
      limits = c(0, 1),
      na.value = "#EFEFEF",
      breaks = c(0, 0.5, 1),
      name = "Jaccard index of the cells exported by a selection with the truth set"
    ) +
    scale_y_continuous(
      breaks = nr:1,
      labels = c(expression(bold(CerebroNexus)), ord[-1]),
      expand = c(0, 0)
    ) +
    scale_x_continuous(expand = c(0, 0)) +
    coord_fixed(xlim = c(a0, b1), ylim = c(-2.2, yt + 0.9), clip = "off") +
    theme_tile +
    theme(
      axis.text.x = element_blank(),
      axis.title = element_blank(),
      plot.margin = margin(1, 3, 1, 1, "mm"),
      legend.position = "bottom",
      legend.key.height = unit(2, "mm"),
      legend.key.width = unit(14, "mm"),
      legend.title.position = "top",
      legend.title = element_text(size = 7),
      legend.text = element_text(size = 7),
      legend.margin = margin(0, 0, 0, 0),
      legend.justification = "right"
    )
  export_fig(g1, "fig-tool-capability", 170, 100)
}
# =============================================================================================== timing figure
if (only %in% c("", "timing")) {
  run <- if (length(pos)) {
    pos[[1L]]
  } else {
    latest_complete_run(file.path(here, "results", "timing"), "starts.tsv")
  }
  message("timing run: ", run)
  rd <- function(f) {
    utils::read.delim(file.path(run, f), stringsAsFactors = FALSE)
  }
  starts <- rd("starts.tsv")
  genes <- rd("genes.tsv")
  builds <- rd("builds.tsv")
  ok <- starts[starts$status == "ok", ]
  ok$mem <- ok$server_peak_gb + ok$browser_peak_gb
  g_ok <- genes[genes$status == "ok" & !is.na(genes$t_s), ]
  bd <- builds[builds$status %in% c("ok", "n/a") & !is.na(builds$artifact_gb), ]
  tiers <- sort(unique(ok$tier))
  full <- max(tiers)
  common <- max(tiers[vapply(
    tiers,
    function(t) length(unique(ok$tool[ok$tier == t])) == length(tools),
    TRUE
  )]) # largest tier all tools reach

  agg <- function(d, v, q = c(0, 1)) {
    d$v <- d[[v]]
    d <- d[!is.na(d$v), ]
    do.call(
      rbind,
      lapply(split(d, list(d$tool, d$tier), drop = TRUE), function(x) {
        data.frame(
          tool = lab(x$tool[[1L]]),
          tier = x$tier[[1L]],
          y = median(x$v),
          lo = unname(quantile(x$v, q[1])),
          hi = unname(quantile(x$v, q[2]))
        )
      })
    )
  }

  # ---- a: scorecard, the common tier and the full data set
  metric_names <- c(
    "Start",
    "Again",
    "Gene 1",
    "Genes 2+",
    "Memory",
    "Build",
    "Size"
  )
  unit_names <- c("(s)", "(s)", "(s)", "(s)", "(GiB)", "(s)", "(GiB)")
  val_at <- function(t) {
    m <- function(d, v, f = NULL) {
      d <- d[d$tier == t, ]
      if (!is.null(f)) {
        d <- d[eval(f, d), ]
      }
      tapply(d[[v]], d$tool, median, na.rm = TRUE)
    }
    list(
      m(ok[ok$kind == "first", ], "t_total_s"),
      m(ok[ok$kind == "again", ], "t_total_s"),
      m(g_ok[g_ok$gene_idx == 1, ], "t_s"),
      m(g_ok[g_ok$gene_idx > 1, ], "t_s"),
      m(ok[ok$kind == "first", ], "mem"),
      m(bd[!is.na(bd$build_s), ], "build_s"),
      m(bd, "artifact_gb")
    )
  }
  card <- do.call(
    rbind,
    lapply(unique(c(common, full)), function(t) {
      vals <- val_at(t)
      do.call(
        rbind,
        lapply(seq_along(metric_names), function(i) {
          v <- as.numeric(vals[[i]][names(tools)])
          present <- names(tools) %in% unique(ok$tool[ok$tier == t])
          v[!present] <- NA
          data.frame(
            tier = t,
            metric = metric_names[i],
            tool = unname(tools),
            v = v,
            rank = rank(v, na.last = "keep", ties.method = "min"),
            present = present
          )
        })
      )
    })
  )
  card <- card[card$present, ]
  cells_label <- function(n) paste0(format(n, big.mark = ","), " cells")
  card$block <- factor(
    ifelse(card$tier == common, cells_label(common), cells_label(full)),
    levels = unique(c(cells_label(common), cells_label(full)))
  )
  card$tool <- factor(card$tool, levels = rev(tools))
  card$metric <- factor(card$metric, levels = metric_names)
  card$txt <- ifelse(
    is.na(card$v),
    "n/a",
    ifelse(
      card$v >= 100,
      sprintf("%.0f", card$v),
      ifelse(card$v >= 10, sprintf("%.1f", card$v), sprintf("%.2f", card$v))
    )
  )
  card$light <- card$rank <= 2 |
    card$rank >= 5 |
    (!is.na(card$rank) &
      card$rank == max(card$rank, na.rm = TRUE) &
      card$tier == full)
  ga2 <- ggplot(card, aes(metric, tool, fill = rank)) +
    geom_tile(width = 0.97, height = 0.94, colour = NA) +
    geom_text(aes(label = txt, colour = light), size = SZ, family = family) +
    facet_grid(block ~ ., scales = "free_y", space = "free_y", switch = "y") +
    scale_fill_gradientn(
      colours = c("#01665E", "#5AB4AC", "#F5F5F5", "#E6C79A", "#B8741A"),
      limits = c(1, 6),
      na.value = "#EDEDED",
      breaks = c(1, 6),
      labels = c("best", "worst"),
      name = "Rank among the tools shown"
    ) +
    scale_colour_manual(
      values = c(`TRUE` = "white", `FALSE` = "black"),
      guide = "none"
    ) +
    scale_x_discrete(position = "top", expand = c(0, 0), labels = function(x) {
      paste0(x, "\n", unit_names[match(x, metric_names)])
    }) +
    scale_y_discrete(expand = c(0, 0)) +
    labs(tag = "a") +
    theme_tile +
    theme(
      axis.title = element_blank(),
      strip.placement = "outside",
      strip.text.y.left = element_text(
        angle = 0,
        hjust = 1,
        face = "bold",
        size = 7
      ),
      legend.position = "bottom",
      legend.key.height = unit(2, "mm"),
      legend.key.width = unit(14, "mm"),
      legend.title.position = "top",
      legend.title = element_text(size = 7),
      legend.text = element_text(size = 7),
      legend.margin = margin(0, 0, 0, 0),
      panel.spacing.y = unit(2, "mm")
    )

  # ---- b, e, f, g: lines over the number of cells; CerebroNexus drawn heavier; the label of each line at its right end
  panel_lines <- function(d, ylab, tag, labels = FALSE) {
    d$cnx <- is_cnx(d$tool)
    d$x <- match(d$tier, tiers) # the numbers of cells are equally spaced: a category axis, not a scale
    g <- ggplot(d, aes(x, y, colour = tool, group = tool)) +
      geom_linerange(
        aes(ymin = lo, ymax = hi),
        linewidth = 0.25,
        show.legend = FALSE
      ) +
      geom_line(aes(linewidth = cnx)) +
      geom_point(aes(shape = tool, size = cnx), stroke = 0.4, fill = "white") +
      scale_linewidth_manual(values = c(`TRUE` = 0.75, `FALSE` = 0.4)) +
      scale_size_manual(values = c(`TRUE` = 1.8, `FALSE` = 1.3)) +
      scale_colour_manual(values = cols, limits = names(cols)) +
      scale_shape_manual(values = shapes, limits = names(shapes)) +
      scale_x_continuous(
        breaks = seq_along(tiers),
        labels = fmt_cells(tiers),
        expand = expansion(add = c(0.35, 0.35))
      ) +
      scale_y_log10(labels = fmt_num) +
      labs(x = "Cells", y = ylab, tag = tag) +
      theme_plot
    if (labels) {
      g <- g +
        geom_text_repel(
          data = do.call(
            rbind,
            lapply(split(d, d$tool), function(x) x[which.min(x$tier), ])
          ),
          aes(label = sh(as.character(tool))),
          size = SZ,
          family = family,
          hjust = 1,
          direction = "y",
          nudge_x = -0.15,
          segment.size = 0.2,
          segment.color = "grey60",
          box.padding = 0.1,
          min.segment.length = 0.1,
          xlim = c(-Inf, NA),
          seed = 1
        )
    }
    g
  }
  gb2 <- panel_lines(
    agg(ok[ok$kind == "first", ], "t_total_s"),
    "Launch to first plot,\nfirst start (s)",
    "b"
  )

  # ---- c: the full data set, when the server answered (open) and when the plot was on screen (filled)
  ob <- ok[ok$tier == full, ]
  ob <- do.call(
    rbind,
    lapply(split(ob, list(ob$tool, ob$kind), drop = TRUE), function(x) {
      data.frame(
        tool = lab(x$tool[[1L]]),
        kind = x$kind[[1L]],
        ready = median(x$t_ready_s),
        total = median(x$t_total_s)
      )
    })
  )
  ob$tool <- factor(ob$tool, levels = rev(levels(droplevels(ob$tool))))
  ob$yy <- as.numeric(ob$tool) + ifelse(ob$kind == "first", 0.17, -0.17)
  ob$kind <- factor(
    ifelse(ob$kind == "first", "first start", "started again"),
    levels = c("first start", "started again")
  )
  ob_pts <- rbind(
    data.frame(
      ob[, c("tool", "kind", "yy")],
      x = ob$ready,
      ev = "server answered"
    ),
    data.frame(ob[, c("tool", "kind", "yy")], x = ob$total, ev = "plot shown")
  )
  ob_pts$ev <- factor(ob_pts$ev, levels = c("server answered", "plot shown"))
  # Legends in grey: the colour is the tool (named on the axis), the glyphs are what the legend explains.
  key_theme <- theme(
    legend.position = "top",
    legend.justification = "left",
    legend.direction = "horizontal",
    legend.box = "horizontal",
    legend.box.just = "left",
    legend.title = element_blank(),
    legend.text = element_text(size = 7, margin = margin(l = 1, r = 4)),
    legend.key.size = unit(3, "mm"),
    legend.key.width = unit(5, "mm"),
    legend.spacing.x = unit(0, "mm"),
    legend.box.spacing = unit(1, "mm"),
    legend.margin = margin(0, 0, 0, 0)
  )
  gc <- ggplot(ob, aes(colour = tool)) +
    geom_segment(
      aes(x = ready, xend = total, y = yy, yend = yy, linetype = kind),
      linewidth = 0.5
    ) +
    geom_point(
      data = ob_pts,
      aes(x = x, y = yy, shape = ev, size = ev),
      stroke = 0.5
    ) +
    scale_colour_manual(values = cols, guide = "none") +
    scale_linetype_manual(
      values = c(`first start` = "solid", `started again` = "22")
    ) +
    scale_shape_manual(values = c(`server answered` = 1, `plot shown` = 16)) +
    scale_size_manual(values = c(`server answered` = 2.4, `plot shown` = 1.5)) +
    guides(
      shape = guide_legend(order = 1, override.aes = list(colour = "grey30")),
      size = guide_legend(order = 1),
      linetype = guide_legend(order = 2, override.aes = list(colour = "grey30"))
    ) +
    scale_x_log10(labels = fmt_num, expand = expansion(mult = c(0.06, 0.06))) +
    scale_y_continuous(
      breaks = seq_along(levels(ob$tool)),
      labels = sh(levels(ob$tool)),
      expand = expansion(add = c(0.45, 0.45))
    ) +
    labs(
      x = paste0("Time at ", fmt_cells(full), " cells (s)"),
      y = NULL,
      tag = "c"
    ) +
    theme_plot +
    key_theme +
    theme(legend.box = "vertical", legend.spacing.y = unit(0.5, "mm"))

  # ---- d: every colouring by a gene at the full data set, the first gene marked
  gz <- g_ok[g_ok$tier == full, ]
  gz$tool <- factor(
    tools[gz$tool],
    levels = rev(levels(droplevels(lab(unique(g_ok$tool[g_ok$tier == full])))))
  )
  gz$first <- gz$gene_idx == 1
  gz_med <- aggregate(t_s ~ tool, gz[!gz$first, ], median)
  gz$what <- factor(
    ifelse(gz$first, "gene 1", "genes 2-20"),
    levels = c("gene 1", "genes 2-20", "median")
  )
  gz_med$what <- factor("median", levels = levels(gz$what))
  gd <- ggplot(gz, aes(t_s, tool, colour = tool)) +
    geom_quasirandom(
      data = gz[!gz$first, ],
      aes(shape = what),
      orientation = "y",
      width = 0.22,
      size = 0.9,
      alpha = 0.75,
      stroke = 0
    ) +
    geom_point(data = gz_med, aes(shape = what), size = 3.2, colour = "black") +
    geom_point(
      data = gz[gz$first, ],
      aes(shape = what),
      size = 2.2,
      fill = "white",
      stroke = 0.6
    ) +
    scale_colour_manual(values = cols, guide = "none") +
    scale_shape_manual(
      values = c(`gene 1` = 23, `genes 2-20` = 16, median = 124),
      drop = FALSE
    ) +
    guides(
      shape = guide_legend(
        override.aes = list(
          colour = c("grey30", "grey30", "black"),
          size = c(2.2, 1.2, 3.2),
          alpha = 1
        )
      )
    ) +
    scale_y_discrete(labels = sh, expand = expansion(add = c(0.45, 0.45))) +
    scale_x_log10(labels = fmt_num) +
    labs(
      x = paste0("Colour by a gene at ", fmt_cells(full), " cells (s)"),
      y = NULL,
      tag = "d"
    ) +
    theme_plot +
    key_theme +
    theme(legend.key.width = unit(3, "mm"))

  ge <- panel_lines(
    agg(g_ok[g_ok$gene_idx > 1, ], "t_s", c(0.1, 0.9)),
    "Later genes (s;\nmedian, 10-90 %)",
    "e"
  )
  gf <- panel_lines(
    agg(ok[ok$kind == "first", ], "mem"),
    "Peak memory, server +\nbrowser (GiB)",
    "f"
  )
  gg <- panel_lines(
    agg(bd[!is.na(bd$build_s), ], "build_s"),
    "Build time\n(s)",
    "g"
  )

  design <- c(
    "BBBBBBCCCCCC",
    "BBBBBBCCCCCC",
    "BBBBBBCCCCCC",
    "DDDDDDEEEEEE",
    "DDDDDDEEEEEE",
    "DDDDDDEEEEEE",
    "FFFFFFGGGGGG",
    "FFFFFFGGGGGG",
    "FFFFFFGGGGGG"
  )
  bottom <- (gb2 + gc + gd + ge + gf + gg) +
    plot_layout(design = paste(design, collapse = "\n"))
  leg_plot <- gb2 +
    scale_colour_manual(
      name = NULL,
      values = cols,
      limits = names(cols),
      labels = sh
    ) +
    scale_shape_manual(
      name = NULL,
      values = shapes,
      limits = names(shapes),
      labels = sh
    ) +
    guides(
      colour = guide_legend(nrow = 2, byrow = TRUE),
      shape = guide_legend(nrow = 2, byrow = TRUE),
      linewidth = "none",
      size = "none"
    ) +
    theme(
      legend.position = "bottom",
      legend.text = element_text(size = 7),
      legend.key.width = unit(7, "mm"),
      legend.key.spacing.x = unit(4, "mm"),
      legend.key.spacing.y = unit(0, "mm"),
      legend.margin = margin(0, 0, 0, 0)
    )
  leg <- cowplot::get_plot_component(
    leg_plot,
    "guide-box-bottom",
    return_all = FALSE
  )
  fig2 <- wrap_elements(full = ga2) /
    bottom /
    wrap_elements(full = leg) +
    plot_layout(heights = c(3.2, 9, 0.7))
  export_fig(
    fig2,
    "fig-tool-timing",
    170,
    205,
    align = bottom,
    align_h_mm = 205 * 9 / 12.2
  )
}

# =============================================================================================== deploy figure (S13)
if (only %in% c("", "deploy")) {
  ddir <- if (nzchar(deploy_dir)) {
    deploy_dir
  } else {
    latest_complete_run(
      file.path(here, "results", "deploy"),
      "task4_update.csv"
    )
  }
  message("deploy run: ", ddir)
  rd_csv <- function(f) {
    utils::read.csv(
      file.path(ddir, f),
      stringsAsFactors = FALSE,
      check.names = FALSE
    )
  }
  t4_build <- rd_csv("task4_build.csv")
  t4_deploy <- rd_csv("task4_deploy.csv")
  t4_state <- rd_csv("task4_state.csv")
  t4_update <- rd_csv("task4_update.csv")

  stopifnot(
    all(t4_build$exit_status == 0),
    all(t4_build$cells == 2638),
    all(t4_deploy$http == 200),
    all(as.logical(t4_deploy$view_drawn))
  )

  t4_tools <- c(
    cerebronexus = "CerebroNexus",
    "cerebronexus (login)" = "CerebroNexus with login",
    shinycell = "ShinyCell",
    isee = "iSEE",
    cellxgene = "cellxgene",
    vitessce = "Vitessce"
  )
  t4_cols <- c(
    "CerebroNexus" = "#D55E00",
    "CerebroNexus with login" = "#E69F00",
    "ShinyCell" = "#009E73",
    "iSEE" = "#56B4E9",
    "cellxgene" = "#7F7F7F",
    "Vitessce" = "#CC79A7"
  )

  dep_times <- t4_deploy
  dep_times$tool[as.logical(dep_times$login)] <- "cerebronexus (login)"
  times <- rbind(
    data.frame(
      tool = t4_build$tool,
      run = t4_build$run,
      metric = "Build (s)",
      seconds = as.numeric(t4_build$seconds),
      stringsAsFactors = FALSE
    ),
    data.frame(
      tool = dep_times$tool,
      run = dep_times$run,
      metric = "Start to main view (s)",
      seconds = as.numeric(dep_times$seconds_to_view),
      stringsAsFactors = FALSE
    )
  )
  stopifnot(all(table(times$tool, times$metric) == 3))
  times$tool <- factor(t4_tools[times$tool], levels = rev(unname(t4_tools)))
  times$metric <- factor(
    times$metric,
    levels = c("Build (s)", "Start to main view (s)")
  )
  med <- stats::aggregate(seconds ~ tool + metric, times, stats::median)

  ga3 <- ggplot(times, aes(seconds, tool, colour = tool)) +
    geom_errorbar(
      data = med,
      aes(xmin = seconds, xmax = seconds),
      orientation = "y",
      width = 0.6,
      linewidth = 0.6
    ) +
    geom_point(shape = 1, size = 1.5, stroke = 0.5) +
    facet_wrap(~metric, nrow = 1, scales = "free_x") +
    scale_x_continuous(
      NULL,
      limits = c(0, NA),
      expand = expansion(mult = c(0, 0.06))
    ) +
    scale_y_discrete(NULL) +
    scale_colour_manual(values = t4_cols, guide = "none") +
    labs(tag = "a") +
    theme_plot +
    theme(
      panel.spacing = unit(4, "mm"),
      panel.grid.major.x = element_line(colour = "grey90", linewidth = 0.25),
      strip.text = element_text(size = 7, face = "bold")
    )

  good <- "#009E73"
  manual_col <- "#E69F00"
  none_col <- "#D9D9D9"
  bad <- "#D55E00"
  neutral <- "#56B4E9"
  mk_cell <- function(tool, capability, label, fill, dark_text = TRUE) {
    data.frame(
      tool = tool,
      capability = capability,
      label = label,
      fill = fill,
      dark_text = dark_text,
      stringsAsFactors = FALSE
    )
  }
  c_login <- "Login\ndocumented"
  c_served <- "Data files served\nwithout login"
  c_restored <- "View state restored\nafter restart"
  c_kept <- "Killed update keeps\nprevious version"
  base_tools <- setdiff(names(t4_tools), "cerebronexus (login)")

  cap_rows <- lapply(base_tools, function(t) {
    reachable <- unique(as.logical(t4_deploy$data_reachable[
      t4_deploy$tool == t
    ]))
    stopifnot(length(reachable) == 1)
    s <- t4_state[t4_state$tool == t, ]
    u <- t4_update[t4_update$tool == t, ]
    stopifnot(as.logical(u$killed_while_running))
    rbind(
      if (t == "cerebronexus") {
        mk_cell(t, c_login, "yes", good, FALSE)
      } else {
        mk_cell(t, c_login, "no", none_col, TRUE)
      },
      if (reachable) {
        mk_cell(t, c_served, "yes (by design)", neutral, TRUE)
      } else {
        mk_cell(t, c_served, "no (404)", good, FALSE)
      },
      switch(
        s$grade,
        done = if (isTRUE(as.logical(s$restored_after_restart))) {
          mk_cell(t, c_restored, "yes", good, FALSE)
        } else {
          stop("unexpected state row for ", t)
        },
        manual = if (isTRUE(as.logical(s$restored_after_restart))) {
          mk_cell(
            t,
            c_restored,
            "manual (restart\nwith saved file)",
            manual_col,
            TRUE
          )
        } else {
          mk_cell(t, c_restored, "manual (not run)", manual_col, TRUE)
        },
        absent = mk_cell(t, c_restored, "absent", none_col, TRUE)
      ),
      if (u$after_kill == "v1") {
        mk_cell(
          t,
          c_kept,
          if (t == "cerebronexus") {
            "yes (staged release)"
          } else {
            "yes (killed before\nwriting)"
          },
          good,
          FALSE
        )
      } else {
        mk_cell(t, c_kept, u$after_kill, bad, FALSE)
      }
    )
  })
  t4_cap <- do.call(rbind, cap_rows)
  t4_cap$tool <- factor(
    t4_tools[t4_cap$tool],
    levels = rev(unname(t4_tools[base_tools]))
  )
  t4_cap$capability <- factor(
    t4_cap$capability,
    levels = unique(t4_cap$capability)
  )

  gb3 <- ggplot(t4_cap, aes(capability, tool, fill = fill)) +
    geom_tile(colour = "white", linewidth = 0.5) +
    geom_text(
      aes(label = label, colour = dark_text),
      size = SZ,
      family = family,
      lineheight = 0.9
    ) +
    scale_fill_identity() +
    scale_colour_manual(
      values = c(`TRUE` = "black", `FALSE` = "white"),
      guide = "none"
    ) +
    scale_x_discrete(NULL, position = "top", expand = c(0, 0)) +
    scale_y_discrete(NULL, expand = c(0, 0)) +
    labs(tag = "b") +
    theme_tile +
    theme(
      axis.text.x.top = element_text(size = 7, lineheight = 0.9)
    )

  fig3 <- wrap_plots(ga3, gb3, ncol = 1, heights = c(1, 1.15))
  export_fig(fig3, "fig-tool-deploy", 170, 105)
}

dir.create(file.path(out_dir, "qa"), showWarnings = FALSE, recursive = TRUE)
utils::write.csv(
  data.frame(
    figure = character(),
    panel = character(),
    ppi = numeric(),
    min_text_pt = numeric(),
    below_6pt = logical(),
    cut_text = logical()
  ),
  file.path(out_dir, "qa", "screenshot-qa.csv"),
  row.names = FALSE
)
