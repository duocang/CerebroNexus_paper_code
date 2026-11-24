# Statistics and reporting helpers shared by the measurement topics (builder_performance, app_export):
# read_tsv, med, the exact rank-sum test and its smallest p-value, number and table formatting.
# The Viewer blackbox harness these were taken from is in viewer_performance/archive/harness-blackbox-v10.

# The machine as a whole: a session starts only when all its CPUs together were below host_idle_pct percent
# for quiet_need_s one-second windows in a row; after host_idle_max_s seconds of waiting it starts anyway and
# is counted as started on a busy host. A run whose CPU canary (proc.R) moved by more than canary_limit
# between any two of its readings says so.
host_idle_pct <- 15
# ... and stay below it for this many one-second readings in a row.
quiet_need_s <- 3

host_idle_max_s <- 600

canary_limit <- 1.2

med <- function(x) {
  if (all(is.na(x))) NA_real_ else stats::median(x, na.rm = TRUE)
}

# ---- what is measured where ------------------------------------------------------------------------
# fixtures.tsv names the large datasets and where each CRB lies below --large-examples.
# coverage.tsv gives every page exactly one dataset: a large fixture, or a demo CRB that ships with
# CerebroNexus (inst/extdata/examples) for the pages no large dataset has. A page is never measured twice.
read_tsv <- function(path) {
  utils::read.delim(
    path,
    stringsAsFactors = FALSE,
    comment.char = "#",
    quote = ""
  )
}

# Version field of a package's DESCRIPTION file.
description_version <- function(path) {
  v <- read.dcf(path, fields = "Version")[1L, "Version"]
  if (is.na(v)) {
    stop("no Version in ", path)
  }
  unname(v)
}

# ---- summary --------------------------------------------------------------------------------------------
fmt_num <- function(x, digits = 1L) {
  ifelse(
    is.na(x),
    "-",
    format(round(x, digits), big.mark = ",", trim = TRUE, nsmall = 0)
  )
}

md_table <- function(df) {
  df[] <- lapply(df, as.character)
  c(
    paste0("| ", paste(names(df), collapse = " | "), " |"),
    paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|"),
    if (nrow(df)) {
      apply(df, 1L, function(r) paste0("| ", paste(r, collapse = " | "), " |"))
    }
  )
}

# Exact two-sided p-value of the rank-sum (Mann-Whitney) test of two small samples: the share of all ways to
# deal the observed values into two groups of these sizes whose rank sum lies at least as far from its
# expectation as the observed one. Equal values share their rank, so ties are exact too. Above `max_perm`
# ways the normal approximation is used. NA when a sample is empty.
rank_sum_p <- function(x, y, max_perm = 50000) {
  x <- x[!is.na(x)]
  y <- y[!is.na(y)]
  nx <- length(x)
  n <- nx + length(y)
  if (!nx || n == nx) {
    return(NA_real_)
  }
  if (choose(n, nx) > max_perm) {
    return(suppressWarnings(stats::wilcox.test(x, y, exact = FALSE)$p.value))
  }
  r <- rank(c(x, y))
  centre <- nx * (n + 1) / 2
  w <- utils::combn(n, nx, function(i) sum(r[i]))
  mean(abs(w - centre) >= abs(sum(r[seq_len(nx)]) - centre) - 1e-9)
}

# The smallest p-value rank_sum_p() can return for samples of these sizes (no ties): the two samples do not
# overlap. 3 and 3 rounds give 0.10, 4 and 4 give 0.029, 5 and 5 give 0.008.
rank_sum_min_p <- function(nx, ny) {
  if (!nx || !ny) NA_real_ else 2 / choose(nx + ny, nx)
}

# The verdict on one comparison of two samples (one observation per round): slower / faster when the exact rank-sum
# test over the rounds gives p <= alpha AND the medians differ by more than `floor`; "not resolved" when they do
# not; "too few rounds" when no outcome could give p <= alpha with these numbers of rounds (3 against 3 cannot).
decide <- function(x, y, floor, alpha = 0.05) {
  x <- x[!is.na(x)]
  y <- y[!is.na(y)]
  p <- rank_sum_p(x, y)
  min_p <- rank_sum_min_p(length(x), length(y))
  change <- if (is.na(p)) {
    "-"
  } else if (min_p > alpha) {
    "too few rounds"
  } else if (p <= alpha && abs(med(y) - med(x)) > floor) {
    if (med(y) > med(x)) "slower" else "faster"
  } else {
    "not resolved"
  }
  list(p = p, change = change)
}

# Compares two sets of observations in long format (`a` = baseline, `b` = candidate): one row per combination of the
# `by` columns, with the medians, the difference, the rank-sum p and the verdict of decide(). `value` names the
# column of the observations; the floor of a row is the larger of `floor_share` of the baseline's median and
# `floor_abs` (the resolution of the clock). A and B of the same revision give the noise of the machine.
compare_long <- function(
  a,
  b,
  by,
  value = "value",
  floor_share = 0.03,
  floor_abs = 0,
  alpha = 0.05
) {
  key <- function(d) do.call(paste, c(d[by], sep = "||"))
  keys <- union(unique(key(a)), unique(key(b)))
  rows <- lapply(keys, function(k) {
    xa <- a[[value]][key(a) == k]
    xb <- b[[value]][key(b) == k]
    ma <- med(xa)
    mb <- med(xb)
    fl <- max(floor_share * abs(ma), floor_abs, na.rm = TRUE)
    d <- decide(xa, xb, fl, alpha)
    first <- if (any(key(a) == k)) {
      a[key(a) == k, by, drop = FALSE][1, , drop = FALSE]
    } else {
      b[key(b) == k, by, drop = FALSE][1, , drop = FALSE]
    }
    cbind(
      first,
      data.frame(
        a = ma,
        b = mb,
        delta = mb - ma,
        delta_pct = if (is.na(ma) || ma == 0) {
          NA_real_
        } else {
          round((mb / ma - 1) * 100, 1)
        },
        n_a = sum(!is.na(xa)),
        n_b = sum(!is.na(xb)),
        p = d$p,
        floor = fl,
        change = d$change,
        stringsAsFactors = FALSE
      )
    )
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

# A message or error text for one cell of a tab-separated table: one line, no tabs.
one_line <- function(x) {
  gsub("[\r\n\t]+", " ", as.character(x))
}

# The run record of a measurement: one `key<TAB>value` line per entry of the list `x` (vectors are joined by commas).
write_manifest <- function(path, x) {
  x <- vapply(x, function(v) paste(v, collapse = ","), "")
  writeLines(c("key\tvalue", paste(names(x), x, sep = "\t")), path)
}
