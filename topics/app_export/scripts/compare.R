# Compares two runs of app_export. Usage (from the root of this repository):
#   Rscript topics/app_export/scripts/compare.R A B [--out compare.md]
# A and B are folders in results/ (by name) or paths. Per scenario and metric: the medians, the difference, the
# exact rank-sum p over the rounds and one of slower / faster / not resolved / too few rounds (the rule of
# STANDARDS.md section 4: p <= 0.05 and a difference above 3 % of A's median and above 15 ms). Memory and output
# size are reported, not judged. Two runs of one revision (`--candidate X` twice) give the noise of the machine.
here <- normalizePath(
  dirname(sub(
    "^--file=",
    "",
    grep("^--file=", commandArgs(FALSE), value = TRUE)[[1L]]
  )),
  winslash = "/"
)
topic <- dirname(here)
shared <- file.path(dirname(topic), "_shared", "measure")
for (f in c("cli.R", "lib.R")) {
  source(file.path(shared, f))
}
args <- commandArgs(TRUE)
pos <- args[
  !startsWith(args, "--") &
    !(seq_along(args) %in% (which(args == "--out") + 1L))
]
opt <- parse_cli(args[
  startsWith(args, "--") | seq_along(args) %in% (which(args == "--out") + 1L)
])
if (length(pos) != 2L) {
  stop("usage: compare.R A B [--out FILE]", call. = FALSE)
}
read_run <- function(x) {
  d <- if (dir.exists(x)) x else file.path(topic, "results", x)
  if (!dir.exists(d)) {
    stop("no such run: ", x, call. = FALSE)
  }
  m <- read_tsv(file.path(d, "manifest.tsv"))
  raw <- read_tsv(file.path(d, "raw.tsv"))
  list(
    id = basename(d),
    manifest = stats::setNames(m$value, m$key),
    raw = raw[raw$status == "ok", , drop = FALSE]
  )
}
a <- read_run(pos[[1L]])
b <- read_run(pos[[2L]])
long <- function(r, metric) {
  data.frame(
    scenario = r$raw$scenario,
    round = r$raw$round,
    value = r$raw[[metric]]
  )
}
differ <- Filter(
  function(k) !identical(unname(a$manifest[k]), unname(b$manifest[k])),
  c(
    "platform",
    "host",
    "cpu",
    "mem_total_mib",
    "r_version",
    "rounds",
    "scenarios",
    "fixtures_md5"
  )
)
lines <- c(
  sprintf("# %s (A) against %s (B)", a$id, b$id),
  "",
  if (identical(a$manifest[["sha"]], b$manifest[["sha"]])) {
    "A and B are of one revision: every difference below is the noise of the machine."
  } else {
    ""
  },
  if (length(differ)) {
    paste0(
      "The runs differ in: ",
      paste(differ, collapse = ", "),
      ". Do not compare them."
    )
  } else {
    ""
  },
  ""
)
for (metric in c("first_s", "repeat_s")) {
  cmp <- compare_long(
    long(a, metric),
    long(b, metric),
    by = "scenario",
    floor_share = 0.03,
    floor_abs = 0.015
  )
  cmp <- data.frame(
    scenario = cmp$scenario,
    A = fmt_num(cmp$a, 2L),
    B = fmt_num(cmp$b, 2L),
    `B - A (%)` = cmp$delta_pct,
    p = signif(cmp$p, 2),
    change = cmp$change,
    check.names = FALSE
  )
  lines <- c(lines, paste0("## ", metric), "", md_table(cmp), "")
}
extra <- do.call(
  rbind,
  lapply(c("cpu_s", "peak_mib", "out_mib"), function(m) {
    sc <- union(unique(a$raw$scenario), unique(b$raw$scenario))
    data.frame(
      metric = m,
      scenario = sc,
      A = fmt_num(
        vapply(sc, function(s) med(a$raw[[m]][a$raw$scenario == s]), 0),
        1L
      ),
      B = fmt_num(
        vapply(sc, function(s) med(b$raw[[m]][b$raw$scenario == s]), 0),
        1L
      )
    )
  })
)
lines <- c(
  lines,
  "## CPU, memory and output size (not judged)",
  "",
  md_table(extra),
  ""
)
writeLines(lines)
if (!is.null(opt$out)) {
  writeLines(lines, opt$out)
}
