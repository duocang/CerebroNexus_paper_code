# H5 writer benchmark: the streaming writer of two CerebroNexus revisions on one cell-major 10x source, in turns.
# Moved from expression_backends (which is strictly frozen on 17a6a35 for BPCells) into builder_performance.
#
# Usage (from the root of this repository):
#   Rscript topics/builder_performance/scripts/h5_writer/run.R --ref REF --baseline REF
#           --source FILE [--cerebro-repo DIR] [--group mm10] [--rounds 5] [--workers 4] [--work DIR] [--allow-dirty]
here <- normalizePath(
  dirname(sub(
    "^--file=",
    "",
    grep("^--file=", commandArgs(FALSE), value = TRUE)[[1L]]
  )),
  winslash = "/"
)
topic <- dirname(dirname(here))
source(file.path(dirname(topic), "_shared", "measure", "cli.R"))
source(file.path(dirname(topic), "_shared", "revision.R"))

opt <- parse_cli(commandArgs(TRUE))
cand_ref <- if (!is.null(opt$ref)) opt$ref else opt$candidate
if (is.null(cand_ref) || is.null(opt$baseline) || is.null(opt$source)) {
  stop(
    "Usage: run.R --ref REF --baseline REF --source FILE [--cerebro-repo DIR] [--group mm10] [--rounds 5] [--workers 4]",
    call. = FALSE
  )
}
group <- if (is.null(opt$group)) "mm10" else opt$group
rounds <- if (is.null(opt$rounds)) 5L else as.integer(opt$rounds)
workers <- if (is.null(opt$workers)) 4L else as.integer(opt$workers)
if (rounds < 5L) {
  warning("fewer than 5 rounds: no outcome can be resolved", call. = FALSE)
}

repo <- if (is.null(opt$cerebro_repo)) {
  cnx_repo_from_env()
} else {
  normalizePath(opt$cerebro_repo, winslash = "/")
}
source_file <- normalizePath(opt$source, winslash = "/", mustWork = TRUE)
on_windows <- .Platform$OS.type == "windows"
rscript <- file.path(
  R.home("bin"),
  if (on_windows) "Rscript.exe" else "Rscript"
)
cache <- cnx_default_cache()
work <- if (is.null(opt$work)) file.path(cache, "h5writer-work") else opt$work
dir.create(work, recursive = TRUE, showWarnings = FALSE)
allow_dirty <- isTRUE(opt$allow_dirty)

revs <- list(
  candidate = install_cerebronexus(
    ref = cand_ref,
    repo = repo,
    cache = cache,
    allow_dirty = allow_dirty
  ),
  baseline = install_cerebronexus(
    ref = opt$baseline,
    repo = repo,
    cache = cache,
    allow_dirty = allow_dirty
  )
)

source(file.path(dirname(topic), "_shared", "measure", "proc.R"))

stamp <- format(Sys.time(), "%Y%m%d-%H%M%S")
runs_root <- file.path(topic, "results", "h5_writer")
any_dirty <- isTRUE(revs$candidate$dirty) || isTRUE(revs$baseline$dirty)
run_id <- sprintf(
  "%s_%s-%s_vs_%s-%s%s",
  stamp,
  revs$baseline$version,
  revs$baseline$s7,
  revs$candidate$version,
  revs$candidate$s7,
  if (any_dirty) "_dirty" else ""
)
run_dir <- file.path(runs_root, run_id)
dir.create(file.path(run_dir, "logs"), recursive = TRUE)
cat("run:", run_dir, "\n")

rows <- list()
kept <- list()
for (r in seq_len(rounds)) {
  order_rv <- if (r %% 2L == 1L) {
    c("candidate", "baseline")
  } else {
    c("baseline", "candidate")
  }
  for (rv in order_rv) {
    gate <- wait_host_idle(max_s = 120)
    out <- file.path(work, sprintf("%s-r%02d.h5", rv, r))
    t0 <- Sys.time()
    res <- system2(
      rscript,
      c(
        "--no-save",
        "--no-restore",
        file.path(here, "measure.R"),
        revs[[rv]]$lib,
        source_file,
        group,
        out,
        workers,
        revs[[rv]]$sha,
        revs[[rv]]$version
      ),
      stdout = TRUE,
      stderr = file.path(run_dir, "logs", sprintf("r%02d-%s.log", r, rv))
    )
    line <- grep("^ROW\t", res, value = TRUE)
    status <- if (length(line)) "ok" else "error"
    kv <- character()
    if (length(line)) {
      pairs <- strsplit(
        strsplit(line, "\t", fixed = TRUE)[[1]][-1],
        "=",
        fixed = TRUE
      )
      kv <- stats::setNames(
        vapply(pairs, `[`, "", 2),
        vapply(pairs, `[`, "", 1)
      )
    }
    rows[[length(rows) + 1L]] <- c(
      round = r,
      revision = rv,
      sha = revs[[rv]]$sha,
      status = status,
      started = format(t0, "%Y-%m-%d %H:%M:%S"),
      idle_wait_s = round(gate$waited_s, 1),
      idle = isTRUE(gate$idle),
      cpu_before = round(gate$cpu_pct, 1),
      kv
    )
    cat(sprintf(
      "[round %d] %-9s %s write=%s s read_genes=%s s\n",
      r,
      rv,
      status,
      kv["write_s"],
      kv["read_genes_s"]
    ))
    if (r == 1L && status == "ok") kept[[rv]] <- out else unlink(out)
  }
}
columns <- unique(unlist(lapply(rows, names)))
raw <- as.data.frame(
  do.call(rbind, lapply(rows, function(x) x[columns])),
  stringsAsFactors = FALSE
)
names(raw) <- columns
utils::write.table(
  raw,
  file.path(run_dir, "raw.tsv"),
  sep = "\t",
  row.names = FALSE,
  quote = FALSE
)

checks <- data.frame(
  check = "same values (round 1 files)",
  result = "not run",
  stringsAsFactors = FALSE
)
if (length(kept) == 2L) {
  g <- "expression"
  same <- TRUE
  for (d in c("shape", "indptr", "barcodes", "genes")) {
    read_d <- function(f) {
      tryCatch(
        as.vector(rhdf5::h5read(
          f,
          paste0(g, "/", d),
          bit64conversion = "double"
        )),
        error = function(e) NULL
      )
    }
    same <- same && identical(read_d(kept$candidate), read_d(kept$baseline))
  }
  n <- as.numeric(raw$nnz[raw$status == "ok"][1])
  step_sz <- 2^27
  for (d in c("indices", "data")) {
    for (s in seq(1, n, by = step_sz)) {
      k <- min(step_sz, n - s + 1)
      same <- same &&
        identical(
          as.vector(rhdf5::h5read(
            kept$candidate,
            paste0(g, "/", d),
            start = s,
            count = k
          )),
          as.vector(rhdf5::h5read(
            kept$baseline,
            paste0(g, "/", d),
            start = s,
            count = k
          ))
        )
      if (!same) break
    }
  }
  checks$result <- if (same) "pass" else "FAIL"
}
unlink(unlist(kept))
utils::write.table(
  checks,
  file.path(run_dir, "checks.tsv"),
  sep = "\t",
  row.names = FALSE,
  quote = FALSE
)

harness <- tryCatch(
  system2("git", c("-C", topic, "rev-parse", "HEAD"), stdout = TRUE)[[1L]],
  error = function(e) NA_character_
)
manifest <- data.frame(
  key = c(
    "benchmark",
    "run_id",
    "candidate_ref",
    "candidate_sha",
    "candidate_version",
    "baseline_ref",
    "baseline_sha",
    "baseline_version",
    "source",
    "source_bytes",
    "source_md5",
    "group",
    "rounds",
    "workers",
    "gzip_level",
    "platform",
    "r_version",
    "harness_commit",
    "started"
  ),
  value = c(
    "h5_writer-v1",
    run_id,
    revs$candidate$ref,
    revs$candidate$sha,
    revs$candidate$version,
    revs$baseline$ref,
    revs$baseline$sha,
    revs$baseline$version,
    source_file,
    file.size(source_file),
    unname(tools::md5sum(source_file)),
    group,
    rounds,
    workers,
    1,
    R.version$platform,
    R.version.string,
    harness,
    stamp
  ),
  stringsAsFactors = FALSE
)
utils::write.table(
  manifest,
  file.path(run_dir, "manifest.tsv"),
  sep = "\t",
  row.names = FALSE,
  quote = FALSE
)

metrics <- c(
  "write_s",
  "read_genes_s",
  "read_genes_again_s",
  "read_subset_s",
  "file_bytes"
)
ok <- raw[raw$status == "ok", ]
lines <- c(
  sprintf(
    "# H5 writer: %s (%s) vs %s (%s)",
    revs$candidate$version,
    revs$candidate$s7,
    revs$baseline$version,
    revs$baseline$s7
  ),
  "",
  sprintf(
    "Source: `%s` (%s non-zero values); %d rounds in turns; %d worker processes; gzip level 1.",
    basename(source_file),
    ok$nnz[1],
    rounds,
    workers
  ),
  sprintf("Equivalence of the round-1 files: **%s**.", checks$result),
  "",
  "| Metric | Baseline (median) | Candidate (median) | Difference | p (exact rank-sum) | Outcome |",
  "|---|---|---|---|---|---|"
)
for (k in metrics) {
  a <- as.numeric(ok[[k]][ok$revision == "baseline"])
  b <- as.numeric(ok[[k]][ok$revision == "candidate"])
  if (!length(a) || !length(b)) {
    next
  }
  ma <- stats::median(a)
  mb <- stats::median(b)
  p <- if (length(unique(c(a, b))) > 1) {
    suppressWarnings(stats::wilcox.test(b, a, exact = TRUE)$p.value)
  } else {
    1
  }
  above_floor <- abs(mb - ma) >
    max(0.03 * abs(ma), if (k == "file_bytes") 0 else 0.015)
  outcome <- if (min(length(a), length(b)) < 5) {
    "too few rounds"
  } else if (p <= 0.05 && above_floor) {
    (if (mb < ma) "faster / smaller" else "slower / larger")
  } else {
    "not resolved"
  }
  lines <- c(
    lines,
    sprintf(
      "| %s | %s | %s | %+.1f %% | %.3f | %s |",
      k,
      format(signif(ma, 4), big.mark = ","),
      format(signif(mb, 4), big.mark = ","),
      100 * (mb - ma) / ma,
      p,
      outcome
    )
  )
}
writeLines(lines, file.path(run_dir, "summary.md"))
cat(lines, sep = "\n")
