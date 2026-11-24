# Check the drawn figures against the Genome Biology rules.
#
#   Rscript topics/_shared/check_figures.R <figures-dir>
#
# Reads the PDFs (page size, embedded fonts, file size), their SVG twins in
# qa/ (every font size and stroke width, in pt) and qa/screenshot-qa.csv (the
# smallest interface text inside each screenshot crop at print size). The
# placed resolution of every screenshot is read back from the PDF with
# `pdfimages -list` and compared with the ppi screenshot-qa.csv assumes, so a
# layout that rescales a crop cannot pass on the QA record alone. Writes
# qa/figure-check.csv and qa/screenshot-placement.csv and stops if a rule fails.

args <- commandArgs(trailingOnly = TRUE)
dir <- args[[1]]
pdfs <- sort(Sys.glob(file.path(dir, "*.pdf")))
rows <- lapply(pdfs, function(pdf) {
  name <- sub("\\.pdf$", "", basename(pdf))
  info <- system2("pdfinfo", shQuote(pdf), stdout = TRUE)
  size <- as.numeric(
    regmatches(info, regexpr("[0-9.]+ x [0-9.]+", info))[[1]] |>
      strsplit(" x ") |>
      unlist()
  )
  size_mm <- size / 72 * 25.4
  fonts <- system2("pdffonts", shQuote(pdf), stdout = TRUE)[-(1:2)]
  fields <- strsplit(trimws(fonts), "\\s+")
  embedded <- vapply(fields, function(f) f[length(f) - 4], "")
  svg <- paste(
    readLines(file.path(dir, "qa", paste0(name, ".svg")), warn = FALSE),
    collapse = "\n"
  )
  font_pt <- as.numeric(sub(
    "font-size: *([0-9.]+)px.*",
    "\\1",
    regmatches(svg, gregexpr("font-size: *[0-9.]+px", svg))[[1]]
  ))
  stroke_pt <- as.numeric(sub(
    "stroke-width: *([0-9.]+).*",
    "\\1",
    regmatches(svg, gregexpr("stroke-width: *[0-9.]+", svg))[[1]]
  ))
  stroke_pt <- stroke_pt[stroke_pt > 0]
  data.frame(
    figure = name,
    width_mm = round(size_mm[1], 1),
    height_mm = round(size_mm[2], 1),
    file_mb = round(file.size(pdf) / 1e6, 2),
    fonts = paste(unique(vapply(fields, `[`, "", 1)), collapse = " "),
    # A figure that is only a screenshot has no fonts at all.
    all_fonts_embedded = all(embedded == "yes"),
    text_sizes_pt = paste(sort(unique(round(font_pt, 2))), collapse = " "),
    min_text_pt = if (length(font_pt)) min(font_pt) else NA_real_,
    min_stroke_pt = if (length(stroke_pt)) {
      round(min(stroke_pt), 3)
    } else {
      NA_real_
    }
  )
})
check <- do.call(rbind, rows)
write.csv(check, file.path(dir, "qa", "figure-check.csv"), row.names = FALSE)
print(check)
shots <- NULL
shots_file <- file.path(dir, "qa", "screenshot-qa.csv")
placement <- NULL
# Figures with screenshots keep a QA record of them; figures without any are checked on the rest.
if (file.exists(shots_file)) {
  shots <- read.csv(shots_file)
  print(shots[, c(
    "figure",
    "panel",
    "ppi",
    "min_text_pt",
    "below_6pt",
    "cut_text"
  )])

  # The placement check needs the pixel size of every crop in the record (px_w, px_h); a record without them
  # (a figure with its own screenshot QA) is checked on resolution and text size only.
  if (all(c("px_w", "px_h") %in% names(shots))) {
    # Screenshots as placed in the PDFs: the crops are drawn without interpolation
    # (point layers rasterised by ggrastr are interpolated), matched to the QA
    # record by figure and pixel size.
    placed <- do.call(
      rbind,
      lapply(pdfs, function(pdf) {
        lines <- system2("pdfimages", c("-list", shQuote(pdf)), stdout = TRUE)[
          -(1:2)
        ]
        if (!length(lines)) {
          return(NULL)
        }
        f <- do.call(rbind, strsplit(trimws(lines), "\\s+"))
        f <- f[f[, 3] == "image" & f[, 10] == "no", , drop = FALSE]
        data.frame(
          id = rep(
            sub("^(figS?[0-9]+).*$", "\\1", sub("[.]pdf$", "", basename(pdf))),
            nrow(f)
          ),
          px_w = as.integer(f[, 4]),
          px_h = as.integer(f[, 5]),
          pdf_ppi = as.integer(f[, 13])
        )
      })
    )
    # "Figure 3" -> fig03, "Supplementary Figure S2" -> figS02.
    # A record named after its PDF (fig-tcell-clone-tracking) is matched by that name.
    is_fig <- grepl("Figure ", shots$figure, fixed = TRUE)
    shots$id <- shots$figure
    n <- sub("^.*Figure ", "", shots$figure[is_fig])
    shots$id[is_fig] <- sprintf(
      "fig%s%02d",
      sub("[0-9]+$", "", n),
      as.integer(sub("^S", "", n))
    )
    # Crops of the same pixel size in one figure pair up in drawing order.
    nth <- function(d) {
      ave(seq_len(nrow(d)), d$id, d$px_w, d$px_h, FUN = seq_along)
    }
    shots$k <- nth(shots)
    placed$k <- nth(placed)
    placement <- merge(
      shots,
      placed,
      by = c("id", "px_w", "px_h", "k"),
      all = TRUE,
      sort = FALSE
    )
    placement$figure[is.na(placement$figure)] <- placement$id[is.na(
      placement$figure
    )]
    placement$printed_min_pt <- round(
      placement$min_text_pt * placement$ppi / placement$pdf_ppi,
      2
    )
    placement <- placement[
      order(placement$id, placement$panel),
      c(
        "figure",
        "panel",
        "capture",
        "width_mm",
        "px_w",
        "px_h",
        "ppi",
        "pdf_ppi",
        "min_text_pt",
        "printed_min_pt"
      )
    ]
    write.csv(
      placement,
      file.path(dir, "qa", "screenshot-placement.csv"),
      row.names = FALSE
    )
    print(placement)
  }
}
problems <- c(
  # 170 mm (double column) or 85 mm (single column); cairo_pdf rounds the page to whole points: 170 mm = 481.9 pt -> 481 pt.
  check$figure[
    abs(check$width_mm - 170) > 0.5 & abs(check$width_mm - 85) > 0.5
  ],
  check$figure[check$height_mm > 225],
  check$figure[check$file_mb > 10],
  check$figure[!check$all_fonts_embedded],
  check$figure[!is.na(check$min_text_pt) & check$min_text_pt < 6],
  check$figure[!is.na(check$min_stroke_pt) & check$min_stroke_pt < 0.25],
  if (!is.null(shots)) {
    c(
      paste(shots$figure, shots$panel)[
        shots$ppi < 300 | (!is.na(shots$min_text_pt) & shots$min_text_pt < 6)
      ],
      # Every crop in the QA record is in its PDF and every crop in a PDF is in
      # the record; each is placed at the recorded ppi (1% allows for the page
      # rounding above), so its text prints at the recorded size.
      if (!is.null(placement)) {
        with(placement, paste(figure, panel)[is.na(pdf_ppi) | is.na(ppi)])
      },
      if (!is.null(placement)) {
        with(
          placement,
          paste(figure, panel)[
            !is.na(pdf_ppi) &
              !is.na(ppi) &
              (abs(pdf_ppi / ppi - 1) > 0.01 |
                pdf_ppi < 300 |
                (!is.na(printed_min_pt) & printed_min_pt < 6))
          ]
        )
      }
    )
  }
)
if (length(problems)) {
  stop(
    "Rule check failed: ",
    paste(unique(problems), collapse = ", "),
    call. = FALSE
  )
}
message("All figures pass.")
