# Which results a measuring suite may keep, and whether its measuring code is still the code its contract names.
#
# harness.tsv (beside this file) has one row per suite that times something: the folder its runs go to, the
# contract its harness writes into every manifest, the files that make up its measuring code and their
# fingerprint. The rules (STANDARDS.md section 4):
#
# - The measuring code of a contract does not change. When the files of a suite no longer give the fingerprint of
#   harness.tsv, the check fails until one of two things is done: the change alters what is measured, so the suite
#   gets a new contract (in its harness and in harness.tsv) and is measured again; or it does not (a comment, a
#   message, a figure function), so the new fingerprint goes into harness.tsv.
# - A suite keeps only results of its current contract: a run whose manifest names another contract fails.
# - A suite keeps one result set, the newest (the runs one --baseline run wrote together share its start time),
#   and at most one noise set (`_base`, `_noise`). Earlier sets are in Git history.
# - Runs cut short (`_partial`) are not results and are ignored.
# Pure functions, no packages: sourced by check_results.R, by the figure scripts and by tests/test-results.R.

`%||%` <- function(a, b) if (is.null(a)) b else a

# The folder of this file, found while source() reads it.
.results_here <- local({
  of <- NULL
  for (f in rev(sys.frames())) {
    if (!is.null(f$ofile)) {
      of <- f$ofile
      break
    }
  }
  if (is.null(of)) "." else dirname(normalizePath(of, winslash = "/"))
})

# The topics folder (the parent of _shared).
topics_root <- function() {
  normalizePath(dirname(.results_here), winslash = "/", mustWork = FALSE)
}

read_registry <- function(path) {
  reg <- utils::read.delim(
    path,
    stringsAsFactors = FALSE,
    colClasses = "character",
    comment.char = "#"
  )
  need <- c("topic", "suite", "results", "contract", "harness", "fingerprint")
  miss <- setdiff(need, names(reg))
  if (length(miss)) {
    stop(
      path,
      " lacks the column(s) ",
      paste(miss, collapse = ", "),
      call. = FALSE
    )
  }
  reg$id <- paste(reg$topic, reg$suite, sep = "/")
  if (anyDuplicated(reg$id)) {
    stop(
      "harness.tsv names a suite twice: ",
      paste(reg$id[duplicated(reg$id)], collapse = ", "),
      call. = FALSE
    )
  }
  reg
}

# Code every measuring suite runs on: resolving and installing the revision, the run record, the shared
# measurement helpers. Part of every suite's fingerprint, so a change to it is a change to every suite.
harness_shared <- paste(
  "../_shared/revision.R ../_shared/revision.sh ../_shared/revision.py",
  "../_shared/runrecord.py ../_shared/measure/**"
)

# The files of a suite's measuring code: `spec` is a space-separated list of globs relative to the topic folder
# (`../_shared/...` reaches the shared code). `DIR/**` is every file below DIR, so a file added there is covered
# without a new entry; a glob after `!` takes files out. Python caches and hidden files never count. `shared` is
# added to every suite. Returned with their paths relative to the topic folder, sorted the same way on every
# system.
harness_files <- function(topic_dir, spec, shared = harness_shared) {
  pats <- strsplit(trimws(paste(spec, shared)), "[[:space:]]+")[[1L]]
  pats <- pats[nzchar(pats)]
  out <- startsWith(pats, "!")
  glob <- function(p) {
    f <- if (grepl("/[*][*]$", p)) {
      base <- file.path(topic_dir, sub("/[*][*]$", "", p))
      rel <- list.files(base, recursive = TRUE, all.files = FALSE)
      file.path(base, rel)
    } else {
      Sys.glob(file.path(topic_dir, p))
    }
    f[!dir.exists(f)]
  }
  inc <- unique(unlist(lapply(pats[!out], glob)))
  exc <- unique(unlist(lapply(sub("^!", "", pats[out]), glob)))
  f <- setdiff(inc, exc)
  rel <- substring(f, nchar(topic_dir) + 2L)
  junk <- grepl("(^|/)__pycache__/|[.]pyc$|(^|/)[.][^./]", rel)
  f <- f[!junk]
  rel <- rel[!junk]
  o <- order(rel, method = "radix")
  stats::setNames(f[o], rel[o])
}

# Every topic is either a measuring suite of harness.tsv or listed in other_topics.tsv (frozen, or keeps no
# measurements), so a topic that times something cannot stay outside the rules unnoticed. Returns the problems.
check_topics <- function(
  root = topics_root(),
  registry = file.path(root, "_shared", "harness.tsv"),
  others = file.path(root, "_shared", "other_topics.tsv")
) {
  dirs <- basename(list.dirs(root, recursive = FALSE))
  dirs <- dirs[!startsWith(dirs, "_") & !startsWith(dirs, ".")]
  measured <- unique(read_registry(registry)$topic)
  ot <- if (file.exists(others)) {
    utils::read.delim(
      others,
      stringsAsFactors = FALSE,
      colClasses = "character",
      comment.char = "#"
    )
  } else {
    data.frame(topic = character(), kind = character())
  }
  problems <- character()
  bad_kind <- setdiff(ot$kind, c("frozen", "no measurements"))
  if (length(bad_kind)) {
    problems <- c(
      problems,
      paste0(
        "other_topics.tsv: kind must be frozen or no measurements, not ",
        paste(bad_kind, collapse = ", ")
      )
    )
  }
  both <- intersect(measured, ot$topic)
  if (length(both)) {
    problems <- c(
      problems,
      paste0(
        "in harness.tsv and other_topics.tsv at once: ",
        paste(both, collapse = ", ")
      )
    )
  }
  none <- setdiff(dirs, c(measured, ot$topic))
  if (length(none)) {
    problems <- c(
      problems,
      paste0(
        "topic(s) in neither harness.tsv nor other_topics.tsv: ",
        paste(none, collapse = ", "),
        ". A topic that times something is a suite of harness.tsv; any other is listed in other_topics.tsv"
      )
    )
  }
  gone <- setdiff(c(measured, ot$topic), dirs)
  if (length(gone)) {
    problems <- c(
      problems,
      paste0("listed but not a topic folder: ", paste(gone, collapse = ", "))
    )
  }
  # a topic without measurements keeps no timing table
  for (t in intersect(ot$topic[ot$kind == "no measurements"], dirs)) {
    f <- list.files(file.path(root, t, "results"), recursive = TRUE)
    f <- f[!grepl("(^|/)logs/", f)]
    hit <- f[grepl(
      "(^|[/_.-])(timings?|benchmarks?|perf|performance)([_.-]|$)",
      basename(f),
      ignore.case = TRUE
    )]
    if (length(hit)) {
      problems <- c(
        problems,
        sprintf(
          paste(
            "%s keeps no measurements (other_topics.tsv) but its results hold %s: timings belong to a measuring",
            "suite of harness.tsv"
          ),
          t,
          paste(hit, collapse = ", ")
        )
      )
    }
  }
  problems
}

# One md5 over the files' relative paths and contents. Line ends are read as LF, so a Windows checkout
# (CRLF) and a Linux one give the same fingerprint.
harness_fingerprint <- function(topic_dir, spec, shared = harness_shared) {
  # the suite's own globs must find its code; the shared code alone is no harness
  if (!length(harness_files(topic_dir, spec, shared = ""))) {
    stop("no file matches ", spec, " in ", topic_dir, call. = FALSE)
  }
  f <- harness_files(topic_dir, spec, shared)
  tmp <- tempfile()
  con <- file(tmp, "wb")
  on.exit({
    close(con)
    unlink(tmp)
  })
  for (i in seq_along(f)) {
    writeBin(charToRaw(paste0(names(f)[[i]], "\n")), con)
    b <- readBin(f[[i]], "raw", file.size(f[[i]]))
    cr <- which(b == as.raw(13L))
    cr <- cr[cr < length(b) & b[cr + 1L] == as.raw(10L)]
    if (length(cr)) {
      b <- b[-cr]
    }
    writeBin(b, con)
  }
  close(con)
  on.exit(unlink(tmp))
  unname(tools::md5sum(tmp))
}

# The run folders of a suite (not the partial ones), the contract each manifest names, and its start time.
manifest_value <- function(run, key) {
  m <- file.path(run, "manifest.tsv")
  if (!file.exists(m)) {
    return(NA_character_)
  }
  t <- utils::read.delim(
    m,
    stringsAsFactors = FALSE,
    colClasses = "character",
    fileEncoding = "UTF-8-BOM"
  )
  if (!all(c("key", "value") %in% names(t))) {
    return(NA_character_)
  }
  v <- t$value[t$key == key]
  if (length(v)) v[[1L]] else NA_character_
}
suite_runs <- function(results_dir) {
  if (!dir.exists(results_dir)) {
    return(character())
  }
  d <- list.dirs(results_dir, recursive = FALSE, full.names = TRUE)
  d[!grepl("_partial$", basename(d))]
}
run_stamp <- function(run) {
  b <- basename(run)
  ifelse(
    grepl("^[0-9]{8}-[0-9]{6}", b),
    substr(b, 1L, 15L),
    NA_character_
  )
}

# Check one suite (a row of the registry). Returns the problems (empty when there are none), the runs of the
# current result set (newest first) and the noise set, and the fingerprint the files give now.
check_suite <- function(row, root = topics_root()) {
  topic_dir <- file.path(root, row$topic)
  problems <- character()
  fp <- tryCatch(
    harness_fingerprint(topic_dir, row$harness),
    error = function(e) {
      problems <<- c(problems, conditionMessage(e))
      NA_character_
    }
  )
  if (!is.na(fp) && !identical(fp, row$fingerprint)) {
    problems <- c(
      problems,
      sprintf(
        paste(
          "the measuring code of %s is not the code of contract %s (fingerprint %s, harness.tsv has %s).",
          "If the change alters what is measured, give the suite a new contract (in its harness and in harness.tsv)",
          "and measure again; if it does not, put %s into harness.tsv."
        ),
        row$id,
        row$contract,
        fp,
        row$fingerprint,
        fp
      )
    )
  }
  files <- harness_files(topic_dir, row$harness)
  if (length(files)) {
    said <- any(vapply(
      files,
      function(f) {
        any(grepl(row$contract, readLines(f, warn = FALSE), fixed = TRUE))
      },
      TRUE
    ))
    if (!said) {
      problems <- c(
        problems,
        sprintf(
          "contract %s of %s appears in none of its measuring files: the harness and harness.tsv disagree",
          row$contract,
          row$id
        )
      )
    }
  }
  runs <- suite_runs(file.path(topic_dir, row$results))
  contract <- vapply(runs, manifest_value, "", key = "contract")
  bad <- is.na(contract) | contract != row$contract
  for (i in which(bad)) {
    problems <- c(
      problems,
      sprintf(
        "%s was measured under contract %s, not %s: remove it (it stays in Git history) or measure again",
        file.path(row$topic, row$results, basename(runs[[i]])),
        if (is.na(contract[[i]])) "(none in its manifest)" else contract[[i]],
        row$contract
      )
    )
  }
  stamp <- run_stamp(runs)
  for (r in runs[is.na(stamp)]) {
    problems <- c(
      problems,
      sprintf(
        "%s is not named <YYYYMMDD-HHMMSS>_...",
        file.path(row$topic, row$results, basename(r))
      )
    )
  }
  noise_stamps <- unique(stamp[grepl("_(base|noise)$", basename(runs))])
  is_noise <- stamp %in% noise_stamps
  sets <- function(sel, what) {
    s <- sort(unique(stamp[sel & !is.na(stamp)]), decreasing = TRUE)
    if (length(s) > 1L) {
      old <- runs[sel & stamp %in% s[-1L]]
      problems <<- c(
        problems,
        sprintf(
          "%s keeps earlier %s beside the newest (%s): remove %s (they stay in Git history)",
          row$id,
          what,
          s[[1L]],
          paste(basename(old), collapse = ", ")
        )
      )
    }
    if (length(s)) runs[sel & stamp == s[[1L]]] else character()
  }
  current <- sets(!is_noise, "result sets")
  noise <- sets(is_noise, "noise sets")
  list(
    id = row$id,
    problems = problems,
    runs = current,
    noise = noise,
    fingerprint = fp
  )
}

check_registry <- function(
  root = topics_root(),
  registry = file.path(root, "_shared", "harness.tsv"),
  ids = NULL
) {
  reg <- read_registry(registry)
  if (!is.null(ids)) {
    unknown <- setdiff(ids, reg$id)
    if (length(unknown)) {
      stop(
        "not in harness.tsv: ",
        paste(unknown, collapse = ", "),
        call. = FALSE
      )
    }
    reg <- reg[reg$id %in% ids, , drop = FALSE]
  }
  stats::setNames(
    lapply(seq_len(nrow(reg)), function(i) check_suite(reg[i, ], root)),
    reg$id
  )
}

# The run folders a figure of the suite may draw: the current result set of a suite that passes the check.
# Stops with the problems otherwise, so no figure is drawn from results the rules do not allow.
current_runs <- function(id, root = topics_root()) {
  res <- check_registry(root, ids = id)[[id]]
  if (length(res$problems)) {
    stop(
      paste(c(paste0(id, ":"), paste("-", res$problems)), collapse = "\n"),
      call. = FALSE
    )
  }
  res$runs
}
