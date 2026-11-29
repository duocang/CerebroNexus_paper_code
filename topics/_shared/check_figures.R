# Check the drawn figures against the Genome Biology rules.
#
#   Rscript topics/_shared/check_figures.R <figures-dir>
#
# Enforces:
#   - Width: 170 mm (double column) or 85 mm (single column), height <= 225 mm, file size <= 10 MB
#   - Fonts: every font embedded (`emb == "yes"`), NO Type 3 fonts, and EVERY font family strictly Arial
#            (blocks silent fallbacks such as LiberationSans or DejaVuSans in WSL/Linux)
#   - Vector elements (via qa/<name>.svg): min text >= 6 pt, min stroke >= 0.25 pt
#   - Screenshots (via qa/screenshot-qa.csv + pdfimages -list): placed ppi >= 300 and printed text >= 6 pt

args <- commandArgs(trailingOnly = TRUE)
dir <- args[[1]]
pdfs <- sort(Sys.glob(file.path(dir, "*.pdf")))
if (!length(pdfs)) {
  stop("No PDF figures found in: ", dir, call. = FALSE)
}

rows <- lapply(pdfs, function(pdf) {
  name <- sub("\\.pdf$", "", basename(pdf))
  info <- system2("pdfinfo", shQuote(pdf), stdout = TRUE)
  page_line <- grep("^Page size:", info, value = TRUE, useBytes = TRUE)[[1]]
  size <- as.numeric(
    regmatches(
      page_line,
      regexpr("[0-9.]+ x [0-9.]+", page_line, useBytes = TRUE)
    )[[1]] |>
      strsplit(" x ") |>
      unlist()
  )
  size_mm <- size / 72 * 25.4
  fonts_raw <- system2("pdffonts", shQuote(pdf), stdout = TRUE)[-(1:2)]
  fonts_raw <- fonts_raw[nzchar(trimws(fonts_raw))]
  fields <- strsplit(trimws(fonts_raw), "\\s+")
  raw_names <- vapply(fields, `[`, "", 1L)
  clean_names <- sub("^[A-Z]{6}\\+", "", raw_names)
  embedded <- vapply(fields, function(f) f[length(f) - 4L], "")
  has_type3 <- any(grepl("\\bType 3\\b", fonts_raw))
  arial_only <- all(grepl("^Arial", clean_names))

  svg_path <- file.path(dir, "qa", paste0(name, ".svg"))
  if (!file.exists(svg_path)) {
    stop(
      "Missing QA SVG twin for ",
      name,
      ": expected ",
      svg_path,
      call. = FALSE
    )
  }
  svg <- paste(readLines(svg_path, warn = FALSE), collapse = "\n")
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
    fonts = paste(unique(clean_names), collapse = " "),
    all_fonts_embedded = all(embedded == "yes") && !has_type3,
    arial_only = arial_only,
    text_sizes_pt = paste(sort(unique(round(font_pt, 2))), collapse = " "),
    min_text_pt = if (length(font_pt)) min(font_pt) else NA_real_,
    min_stroke_pt = if (length(stroke_pt)) {
      round(min(stroke_pt), 3)
    } else {
      NA_real_
    },
    stringsAsFactors = FALSE
  )
})
check <- do.call(rbind, rows)
dir.create(file.path(dir, "qa"), recursive = TRUE, showWarnings = FALSE)
write.csv(check, file.path(dir, "qa", "figure-check.csv"), row.names = FALSE)
print(check)

shots <- NULL
shots_file <- file.path(dir, "qa", "screenshot-qa.csv")
placement <- NULL
if (file.exists(shots_file)) {
  shots <- read.csv(shots_file)
  if (nrow(shots) > 0L) {
    print(shots[, c(
      "figure",
      "panel",
      "ppi",
      "min_text_pt",
      "below_6pt",
      "cut_text"
    )])
  }

  if (nrow(shots) > 0L && all(c("px_w", "px_h") %in% names(shots))) {
    placed <- do.call(
      rbind,
      lapply(pdfs, function(pdf) {
        lines <- system2("pdfimages", c("-list", shQuote(pdf)), stdout = TRUE)[
          -(1:2)
        ]
        lines <- lines[nzchar(trimws(lines))]
        if (!length(lines)) {
          return(NULL)
        }
        f <- do.call(rbind, strsplit(trimws(lines), "\\s+"))
        f <- f[f[, 3] == "image" & f[, 10] == "no", , drop = FALSE]
        if (!nrow(f)) {
          return(NULL)
        }
        data.frame(
          id = rep(
            sub("^(figS?[0-9]+).*$", "\\1", sub("[.]pdf$", "", basename(pdf))),
            nrow(f)
          ),
          px_w = as.integer(f[, 4]),
          px_h = as.integer(f[, 5]),
          pdf_ppi = as.integer(f[, 13]),
          stringsAsFactors = FALSE
        )
      })
    )
    is_fig <- grepl("Figure ", shots$figure, fixed = TRUE)
    shots$id <- shots$figure
    n <- sub("^.*Figure ", "", shots$figure[is_fig])
    shots$id[is_fig] <- sprintf(
      "fig%s%02d",
      sub("[0-9]+$", "", n),
      as.integer(sub("^S", "", n))
    )
    nth <- function(d) {
      ave(seq_len(nrow(d)), d$id, d$px_w, d$px_h, FUN = seq_along)
    }
    shots$k <- nth(shots)
    if (!is.null(placed) && nrow(placed) > 0L) {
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
}

problems <- c(
  check$figure[
    abs(check$width_mm - 170) > 0.5 & abs(check$width_mm - 85) > 0.5
  ],
  check$figure[check$height_mm > 225],
  check$figure[check$file_mb > 10],
  check$figure[!check$all_fonts_embedded],
  paste0(
    check$figure[!check$arial_only],
    " (non-Arial font: ",
    check$fonts[!check$arial_only],
    ")"
  )[!check$arial_only],
  check$figure[!is.na(check$min_text_pt) & check$min_text_pt < 6],
  check$figure[!is.na(check$min_stroke_pt) & check$min_stroke_pt < 0.25],
  if (!is.null(shots) && nrow(shots) > 0L) {
    c(
      paste(shots$figure, shots$panel)[
        shots$ppi < 300 | (!is.na(shots$min_text_pt) & shots$min_text_pt < 6)
      ],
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
