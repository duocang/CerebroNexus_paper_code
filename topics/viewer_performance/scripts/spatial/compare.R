# The verdicts on a viewer_performance run, and its summary.md. Usage (from the root of this repository):
#   Rscript topics/viewer_performance/scripts/spatial/compare.R RUN_DIR [--baseline LABEL]
# RUN_DIR holds raw.tsv and manifest.tsv (written by perf.py). Every revision of the run is compared with the
# baseline (the first one, or --baseline) per dataset and measure: medians, the difference, the exact rank-sum p over
# the rounds and slower / faster / not resolved / too few rounds (STANDARDS.md section 4: p <= 0.05 and a
# difference above 3 % of the baseline's median and above one frame, 16.7 ms). Two copies of one revision
# (`--versions X X`) give the noise of the machine: nothing smaller than what they show is a result.
here <- normalizePath(
  dirname(sub(
    "^--file=",
    "",
    grep("^--file=", commandArgs(FALSE), value = TRUE)[[1L]]
  )),
  winslash = "/"
)
shared <- file.path(dirname(dirname(dirname(here))), "_shared", "measure")
for (f in c("cli.R", "lib.R")) {
  source(file.path(shared, f))
}
args <- commandArgs(TRUE)
run <- args[[1L]]
opt <- parse_cli(args[-1L])
raw <- read_tsv(file.path(run, "raw.tsv"))
raw <- raw[raw$status == "ok", , drop = FALSE]
# runs of the first version of this suite call the value `value_ms` and have no unit: they are all times
if (!"value" %in% names(raw)) {
  raw$value <- raw$value_ms
}
if (!"unit" %in% names(raw)) {
  raw$unit <- "ms"
}
m <- read_tsv(file.path(run, "manifest.tsv"))
m <- stats::setNames(m$value, m$key)
# The revisions in the order they were named (the first is the baseline), not in the order of the rows.
named <- if ("revisions" %in% names(m)) {
  sub("=.*$", "", strsplit(m[["revisions"]], ",", fixed = TRUE)[[1L]])
} else {
  character()
}
labels <- c(
  intersect(named, unique(raw$revision)),
  setdiff(unique(raw$revision), named)
)
base <- if (is.null(opt$baseline)) labels[[1L]] else opt$baseline
if (!base %in% labels) {
  stop("no revision called ", base, " in ", run, call. = FALSE)
}
frame_ms <- 1000 / 60
lines <- c(sprintf("# %s", basename(run)), "")
rows <- list()
floors <- c(ms = frame_ms, MiB = 5) # a difference below one frame (times) or 5 MiB (memory) is not worth a name
for (rev in setdiff(labels, base)) {
  for (unit in intersect(names(floors), unique(raw$unit))) {
    cmp <- compare_long(
      raw[raw$revision == base & raw$unit == unit, ],
      raw[raw$revision == rev & raw$unit == unit, ],
      by = c("scenario", "metric"),
      value = "value",
      floor_share = 0.03,
      floor_abs = floors[[unit]]
    )
    if (!nrow(cmp)) {
      next
    }
    rows[[paste(rev, unit)]] <- data.frame(
      dataset = cmp$scenario,
      measure = cmp$metric,
      unit = unit,
      baseline = fmt_num(cmp$a, 0L),
      revision = rev,
      value = fmt_num(cmp$b, 0L),
      `change (%)` = cmp$delta_pct,
      p = signif(cmp$p, 2),
      verdict = cmp$change,
      check.names = FALSE
    )
  }
}
if (length(rows)) {
  tab <- do.call(rbind, rows)
  lines <- c(
    lines,
    sprintf(
      "Baseline: %s. Medians over the rounds; times in ms, memory in MiB.",
      base
    ),
    "",
    md_table(tab),
    ""
  )
} else {
  meds <- stats::aggregate(value ~ scenario + metric + unit, raw, med)
  meds$value <- fmt_num(meds$value, 0L)
  lines <- c(
    lines,
    "One revision: medians over the rounds (ms; memory in MiB).",
    "",
    md_table(meds),
    ""
  )
}
problems <- character()
if (!is.na(m["failed_sessions"]) && as.integer(m["failed_sessions"]) > 0L) {
  problems <- c(problems, sprintf("%s sessions failed", m["failed_sessions"]))
}
if (
  !is.na(m["host_busy_sessions"]) && as.integer(m["host_busy_sessions"]) > 0L
) {
  problems <- c(
    problems,
    sprintf("%s sessions started on a busy machine", m["host_busy_sessions"])
  )
}
if (!is.na(m["idle_gate"]) && m[["idle_gate"]] == "unavailable") {
  problems <- c(
    problems,
    "the idle gate was not available (psutil missing): the machine was not checked for being quiet"
  )
}
if (!is.na(m["rounds"]) && as.integer(m["rounds"]) < 5L) {
  problems <- c(
    problems,
    sprintf(
      "only %s rounds: no verdict can be reached (at least 5 needed)",
      m["rounds"]
    )
  )
}
if (length(problems)) {
  lines <- c(lines, "## Problems", "", paste("-", problems), "")
}
writeLines(lines, file.path(run, "summary.md"))
writeLines(lines)
