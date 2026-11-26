# Every topic has the same layout, one entry point and one way to name its revision (STANDARDS.md). Run from the
# root of this repository:
#   Rscript -e 'testthat::test_file("topics/tests/test-layout.R")'
library(testthat)
topics <- if (file.exists(file.path(getwd(), "cerebronexus.pin"))) {
  getwd()
} else if (file.exists(file.path(getwd(), "..", "cerebronexus.pin"))) {
  normalizePath(file.path(getwd(), ".."))
} else {
  normalizePath(file.path(getwd(), "topics"))
}
names_of_topics <- setdiff(
  basename(list.dirs(topics, recursive = FALSE)),
  c("tests", "_shared")
)
readme_head <- function(t) {
  x <- readLines(file.path(topics, t, "README.md"), warn = FALSE)
  trimws(x[seq_len(min(length(x), 15L))])
}
field <- function(t, key) {
  prefix <- paste0("- **", key, "**:")
  h <- readme_head(t)
  h <- h[startsWith(h, prefix)]
  if (length(h)) {
    trimws(substring(h[[1L]], nchar(prefix) + 1L))
  } else {
    NA_character_
  }
}

test_that("there are topics", {
  expect_gt(length(names_of_topics), 0L)
})

test_that("every topic has a README with the five lines and a run.sh", {
  for (t in names_of_topics) {
    expect_true(file.exists(file.path(topics, t, "README.md")), info = t)
    expect_true(file.exists(file.path(topics, t, "run.sh")), info = t)
    for (k in c("Version", "Platform", "Run", "Results", "Figures")) {
      expect_false(is.na(field(t, k)), info = paste(t, k))
    }
    expect_match(
      field(t, "Run"),
      paste0("topics/", t, "/run.sh"),
      fixed = TRUE,
      info = t
    )
  }
})

test_that("the Version line is pin or frozen, and only frozen topics keep a lock", {
  for (t in names_of_topics) {
    v <- field(t, "Version")
    lock <- file.exists(file.path(topics, t, "cerebronexus.lock"))
    if (startsWith(v, "frozen ")) {
      expect_match(v, "^frozen [0-9a-f]{7,40}$", info = t)
      expect_true(lock, info = paste(t, "frozen needs its cerebronexus.lock"))
    } else {
      expect_true(startsWith(v, "pin"), info = t)
      expect_false(lock, info = paste(t, "must read the pin, not keep a lock"))
    }
  }
})

test_that("results are in results/ (a frozen topic names its own folder)", {
  for (t in names_of_topics) {
    r <- field(t, "Results")
    frozen <- startsWith(field(t, "Version"), "frozen ")
    if (!frozen) {
      expect_true(startsWith(r, "`results/`"), info = t)
    }
  }
})

test_that("topics/README.md lists every topic", {
  idx <- paste(
    readLines(file.path(topics, "README.md"), warn = FALSE),
    collapse = "\n"
  )
  for (t in names_of_topics) {
    expect_true(grepl(paste0("[`", t, "`]"), idx, fixed = TRUE), info = t)
  }
})

test_that("the entry points are valid bash", {
  bash <- Sys.which("bash")
  skip_if(!nzchar(bash), "no bash")
  skip_if(
    .Platform$OS.type == "windows",
    "bash on Windows is the WSL launcher; checked in WSL"
  )
  for (t in names_of_topics) {
    status <- suppressWarnings(system2(
      bash,
      c("-n", shQuote(file.path(topics, t, "run.sh"))),
      stdout = FALSE,
      stderr = FALSE
    ))
    expect_identical(status, 0L, info = t)
  }
})

test_that("the comparison topics default to the pin", {
  has <- function(f, pattern) {
    grepl(
      pattern,
      paste(readLines(file.path(topics, f), warn = FALSE), collapse = "\n"),
      fixed = TRUE
    )
  }
  expect_true(has("viewer_performance/scripts/spatial/perf.py", "pin.commit()"))
  expect_true(has("tool_comparison/scripts/bench.py", "pin.commit()"))
})
