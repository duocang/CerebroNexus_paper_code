# Unit tests of the pure functions in scripts/pages/lib.R: the plan, the run folder name, aggregation, the
# summary and the comparison of two runs. Run from the repository root:
#   Rscript -e 'testthat::test_dir("topics/viewer_performance/tests")'
source(file.path("..", "scripts", "pages", "lib.R"))

tsv <- function(name) read_tsv(file.path("..", "scripts", "pages", name))

obs <- function(
  page,
  visit = "cold",
  visual = 1000,
  status = "ok",
  dataset = "1m",
  round = 1L,
  arg = NA_character_,
  session = NULL,
  ...
) {
  d <- data.frame(
    dataset = dataset,
    round = round,
    session = if (is.null(session)) paste(dataset, page, round) else session,
    page = page,
    visit = visit,
    status = status,
    arg = arg,
    visual_complete_ms = visual,
    stringsAsFactors = FALSE
  )
  for (m in setdiff(standard_metrics, names(d))) {
    d[[m]] <- 100
  }
  d$run_peak_r_mib <- 2000
  d$run_peak_chrome_mib <- 500
  d$server_start_s <- 10
  extra <- list(...)
  for (n in names(extra)) {
    d[[n]] <- extra[[n]]
  }
  d
}

test_that("the shipped plan measures every page exactly once, on 1m, ren, cosmx or a demo", {
  cov <- tsv("coverage.tsv")
  act <- tsv("actions.tsv")
  fx <- tsv("fixtures.tsv")
  expect_false(anyDuplicated(cov$page) > 0)
  expect_setequal(fx$name, c("1m", "ren", "cosmx"))
  expect_false(any(grepl("^(/|[A-Za-z]:)", fx$crb))) # paths below --large-examples, never absolute
  plan <- build_plan(cov, act, fx$name, c("example", "demo_trekker"))
  expect_equal(nrow(plan), nrow(cov))
  expect_length(attr(plan, "uncovered"), 0L)
  expect_equal(plan$dataset[plan$page == "overview"], "1m")
  expect_equal(plan$dataset[plan$page == "immune_repertoire"], "ren")
  expect_equal(plan$dataset[plan$page == "spatial"], "cosmx")
  expect_true(all(plan$large[plan$dataset %in% fx$name]))
  # large fixtures first, in the order of fixtures.tsv
  expect_equal(unique(plan$dataset)[1:3], c("1m", "ren", "cosmx"))
  expect_equal(
    plan$actions[plan$page == "overview"],
    "overview.colour_by,overview.zoom,overview.lasso"
  )
  # every action in actions.tsv is implemented in hook.js
  hook <- paste(
    readLines(file.path("..", "scripts", "pages", "hook.js")),
    collapse = "\n"
  )
  for (a in act$action) {
    expect_true(grepl(sprintf("'%s'", a), hook, fixed = TRUE), info = a)
  }
})

test_that("a page listed twice, or an action of an unknown page, stops the plan", {
  expect_error(
    build_plan(
      data.frame(page = c("a", "a"), dataset = "x"),
      data.frame(action = character(), page = character())
    ),
    "twice"
  )
  expect_error(
    build_plan(
      data.frame(page = "a", dataset = "x"),
      data.frame(action = "b.go", page = "b")
    ),
    "does not"
  )
})

test_that("a demo the revision does not ship is not measured but listed", {
  plan <- build_plan(
    data.frame(
      page = c("overview", "trekker"),
      dataset = c("1m", "demo_trekker")
    ),
    data.frame(action = "trekker.colour_by", page = "trekker"),
    "1m",
    "example"
  )
  expect_equal(plan$page, "overview")
  expect_equal(attr(plan, "uncovered"), "trekker")
})

test_that("--pages keeps only those pages and rejects unknown ones", {
  plan <- build_plan(
    data.frame(page = c("overview", "groups", "about"), dataset = "1m"),
    data.frame(action = character(), page = character()),
    "1m"
  )
  expect_equal(
    subset_plan(plan, c("about", "overview"))$page,
    c("overview", "about")
  )
  expect_error(subset_plan(plan, "nope"), "not in the plan")
})

test_that("all fixtures must exist below --large-examples", {
  root <- tempfile()
  dir.create(file.path(root, "1m"), recursive = TRUE)
  file.create(file.path(root, "1m", "a.crb"))
  fx <- data.frame(name = c("1m", "ren"), crb = c("1m/a.crb", "ren/b.crb"))
  expect_error(fixture_paths(fx, root), "ren")
  expect_error(fixture_paths(fx, file.path(root, "nope")), "no such directory")
  p <- fixture_paths(fx[1, ], root)
  expect_named(p, "1m")
  expect_true(file.exists(p[["1m"]]))
})

test_that("the run folder names the date, CerebroNexus version and sha7 in chronological order", {
  t <- as.POSIXct("2026-10-29 19:23:05", tz = "UTC")
  expect_equal(
    run_dir_name("5.4.0", "1a2b3c4d5e6f", t),
    "20261029-192305_5.4.0_1a2b3c4"
  )
  expect_equal(
    run_dir_name("5.4.0", "1a2b3c4d5e6f", t, partial = TRUE),
    "20261029-192305_5.4.0_1a2b3c4_partial"
  )
  # the baseline of a noise check measures the same revision at the same time: a tag keeps the folders apart
  expect_equal(
    run_dir_name("5.4.0", "1a2b3c4d5e6f", t, partial = TRUE, tag = "base"),
    "20261029-192305_5.4.0_1a2b3c4_base_partial"
  )
  expect_equal(
    run_dir_name("5.4.0", "1a2b3c4d5e6f", t, dirty = TRUE),
    "20261029-192305_5.4.0_1a2b3c4_dirty"
  )
  f <- tempfile()
  writeLines(c("Package: CerebroNexus", "Version: 5.4.0"), f)
  expect_equal(description_version(f), "5.4.0")
})

test_that("pages are medians over the rounds that finished, with the range", {
  raw <- rbind(
    obs("overview", visual = 1000, round = 1L),
    obs("overview", visual = 3000, round = 2L),
    obs("overview", visual = 9000, round = 3L, status = "timeout"),
    obs("overview.zoom", "action", visual = 200, arg = "in")
  )
  p <- page_table(raw)
  expect_equal(p$page, c("overview", "overview.zoom"))
  expect_equal(p$visual_complete_ms[[1L]], 2000)
  expect_equal(c(p$visual_min_ms[[1L]], p$visual_max_ms[[1L]]), c(1000, 3000))
  expect_equal(p$ok_frac[[1L]], 2 / 3)
  expect_equal(p$not_ok[[1L]], "timeout")
  expect_equal(p$arg[[2L]], "in")
})

test_that("memory is the largest session peak per dataset", {
  raw <- rbind(
    obs("overview", run_peak_r_mib = 3000),
    obs("groups", run_peak_r_mib = 5000),
    obs("spatial", dataset = "cosmx", run_peak_r_mib = 1000)
  )
  m <- memory_table(raw)
  expect_equal(m$dataset, c("1m", "cosmx"))
  expect_equal(m$r_peak_mib, c(5000, 1000))
  expect_equal(m$sessions, c(2L, 1L))
})

test_that("server steps report the median and the worst status", {
  s <- data.frame(
    label = "run",
    dataset = "1m",
    round = 1:3,
    step = "read_crb",
    ms = c(10, 30, NA),
    status = c("ok", "ok", "error"),
    value = NA,
    hash = c("h", "h", "")
  )
  t <- server_table(s)
  expect_equal(t$ms, 20)
  expect_equal(t$status, "error")
  expect_equal(t$hash, "h")
})

test_that("the summary lists every page, problems and pages without a dataset", {
  raw <- rbind(obs("loadData", "initial"), obs("overview", status = "error"))
  f <- tempfile(fileext = ".md")
  write_summary(
    f,
    list(
      version = "5.4.0",
      run_id = "r",
      ref = "HEAD",
      sha = "abc",
      rounds = 1L,
      sessions = 2L,
      failed = 0L,
      datasets = "1m",
      host = "h",
      os = "o",
      cpu = "c",
      r_version = "R",
      chrome = "Chrome",
      renderer = "gpu",
      uncovered = "trekker"
    ),
    page_table(raw),
    memory_table(raw),
    NULL,
    problems = "something"
  )
  s <- readLines(f)
  expect_true(any(grepl("CerebroNexus 5.4.0", s)))
  expect_true(any(grepl("| loadData | initial | 1m | ok |", s, fixed = TRUE)))
  expect_true(any(grepl("error (0/1 ok)", s, fixed = TRUE)))
  expect_true(any(grepl("trekker", s)))
  expect_true(any(grepl("something", s)))
})

run_of <- function(
  pages,
  manifest = c(
    contract = "blackbox-v8",
    platform = "windows",
    host = "h",
    cpu = "c",
    memory_measure = "m",
    plan_md5 = "p",
    fixtures_md5 = "f",
    version = "5.4.0"
  ),
  id = "A"
) {
  list(id = id, manifest = manifest, pages = page_table(pages), raw = pages)
}
# One page measured in several rounds: `visual` gives the value of each round.
rounds_of <- function(page, visual, visit = "cold", ...) {
  do.call(
    rbind,
    lapply(seq_along(visual), function(r) {
      obs(page, visit, visual[[r]], round = r, ...)
    })
  )
}

test_that("the exact rank-sum test counts the ways two samples could have been dealt", {
  expect_equal(rank_sum_p(1:5, 6:10), 2 / 252) # no overlap, 5 against 5: the two extreme deals of 252
  expect_equal(rank_sum_p(6:10, 1:5), 2 / 252) # two-sided
  expect_equal(rank_sum_p(1:3, 4:6), 0.1) # 3 against 3 cannot do better than 2 of 20
  expect_equal(rank_sum_p(c(1, 2, 3, 4), c(5, 6, 7, 8)), 2 / 70)
  expect_equal(rank_sum_p(c(5, 5, 5), c(5, 5, 5)), 1) # ties share their rank: nothing to tell apart
  expect_equal(
    rank_sum_p(c(1, 3, 5), c(2, 4, 6)),
    stats::wilcox.test(c(1, 3, 5), c(2, 4, 6), exact = TRUE)$p.value
  )
  expect_equal(
    rank_sum_p(c(1, 2, 7, 9, 11), c(3, 8, 10, 12, 13)),
    stats::wilcox.test(
      c(1, 2, 7, 9, 11),
      c(3, 8, 10, 12, 13),
      exact = TRUE
    )$p.value
  )
  expect_true(is.na(rank_sum_p(numeric(), 1:3)))
  expect_equal(rank_sum_p(c(1, NA, 2), c(3, 4)), rank_sum_p(1:2, 3:4))
  expect_equal(
    c(rank_sum_min_p(3, 3), rank_sum_min_p(4, 4), rank_sum_min_p(5, 5)),
    c(0.1, 2 / 70, 2 / 252)
  )
  expect_lte(rank_sum_min_p(default_rounds, default_rounds), compare_alpha) # the default number of rounds can show a difference
  # many rounds: the normal approximation, close to the exact value
  x <- seq(1, 39, by = 2)
  y <- seq(20, 58, by = 2)
  expect_equal(
    rank_sum_p(x, y),
    stats::wilcox.test(x, y, exact = FALSE)$p.value
  )
})

test_that("comparing two runs marks slower and faster from the rounds, and pages that stopped finishing", {
  a <- run_of(rbind(
    rounds_of("overview", c(1000, 1010, 1020, 1030, 1040)),
    rounds_of("groups", c(1000, 1100, 1200, 1300, 1400)),
    rounds_of("about", c(300, 300, 300, 300, 300)),
    rounds_of("trajectory", c(900, 910, 920, 930, 940)),
    rounds_of("color_management", c(400, 401, 402, 403, 404)),
    rounds_of("overview.zoom", c(100, 100, 100, 100, 100), "action", arg = "in")
  ))
  b <- run_of(
    rbind(
      rounds_of("overview", c(1300, 1310, 1320, 1330, 1340)),
      rounds_of("groups", c(1050, 1150, 1250, 1350, 1450)),
      rounds_of("about", c(300, 300, 300, 300, 300), status = "timeout"),
      rounds_of("trajectory", c(300, 310, 320, 330, 340)),
      rounds_of("color_management", c(410, 411, 412, 413, 414)),
      rounds_of(
        "overview.zoom",
        c(100, 100, 100, 100, 100),
        "action",
        arg = "out"
      ),
      rounds_of("spatial", c(1, 2, 3, 4, 5), dataset = "cosmx")
    ),
    id = "B"
  )
  cmp <- compare_runs(a, b)
  ch <- stats::setNames(cmp$table$change, cmp$table$page)
  expect_equal(ch[["overview"]], "slower") # every round of B above every round of A, by more than a frame
  expect_equal(ch[["groups"]], "not resolved") # the rounds overlap
  expect_equal(ch[["about"]], "stopped finishing")
  expect_equal(ch[["trajectory"]], "faster")
  expect_equal(ch[["color_management"]], "not resolved") # separated, but by 10 ms: less than a frame (100 ms when not recorded)
  expect_equal(ch[["spatial"]], "only in B")
  expect_match(
    cmp$table$note[cmp$table$page == "overview.zoom"],
    "different value"
  )
  expect_equal(cmp$table$delta_pct[cmp$table$page == "overview"], 29.4)
  expect_equal(cmp$table$p[cmp$table$page == "overview"], 2 / 252)
  expect_equal(cmp$table$n_a[cmp$table$page == "overview"], 5L)
  expect_length(cmp$differ, 0L)
  expect_false(cmp$paired)
  expect_false(cmp$same_revision)
  out <- compare_lines(cmp, a, b)
  expect_true(any(grepl("same contract, platform", out)))
  expect_true(any(grepl("were not made together", out)))
  expect_true(any(grepl(
    "Slower: 1; faster: 1; suggestive: 0; stopped finishing: 1; not resolved: 3; too few rounds: 0.",
    out,
    fixed = TRUE
  )))
  expect_true(any(grepl("5 rows were tested together", out, fixed = TRUE)))
  # Holm over the 5 rows tested: the two separated rows hold (2/252 times 5, then 4)
  expect_equal(cmp$table$p_holm[cmp$table$page == "overview"], 5 * 2 / 252)
  expect_equal(unname(cmp$table$shift[cmp$table$page == "trajectory"]), -600)
})

test_that("rows are tested together: a row that only chance among many would mark is suggestive, not slower", {
  r7 <- function(page, v) rounds_of(page, v)
  same <- do.call(
    rbind,
    lapply(sprintf("page%02d", 1:8), function(p) r7(p, rep(500, 7)))
  )
  a_vals <- 1000 + 100 * (1:7)
  b2 <- a_vals + 350
  b2[[1L]] <- a_vals[[7L]] - 50 # one round of B among those of A
  a <- run_of(rbind(r7("overview", a_vals), r7("groups", a_vals), same))
  b <- run_of(
    rbind(r7("overview", a_vals + 1000), r7("groups", b2), same),
    id = "B"
  )
  cmp <- compare_runs(a, b)
  ch <- stats::setNames(cmp$table$change, cmp$table$page)
  expect_equal(ch[["overview"]], "slower") # 2/3432, times 10 rows: 0.006
  expect_equal(ch[["groups"]], "suggestive") # 0.0064 alone, times 9 after the first: 0.058
  expect_true(cmp$table$p[cmp$table$page == "groups"] <= compare_alpha)
  expect_gt(cmp$table$p_holm[cmp$table$page == "groups"], compare_alpha)
  expect_true(any(grepl(
    "suggestive: 1",
    compare_lines(cmp, a, b),
    fixed = TRUE
  )))
  # 5 rounds against 5 cannot mark a row among 10: no outcome survives the adjustment
  a5 <- run_of(rbind(
    rounds_of("overview", 1:5 * 100),
    do.call(
      rbind,
      lapply(sprintf("p%02d", 1:9), function(p) rounds_of(p, rep(1, 5)))
    )
  ))
  b5 <- run_of(
    rbind(
      rounds_of("overview", 1:5 * 100 + 5000),
      do.call(
        rbind,
        lapply(sprintf("p%02d", 1:9), function(p) rounds_of(p, rep(1, 5)))
      )
    ),
    id = "B"
  )
  expect_equal(compare_runs(a5, b5)$table$change[[1L]], "too few rounds")
  # the default number of rounds can mark a row among the about 40 rows of a full plan
  expect_lte(rank_sum_min_p(default_rounds, default_rounds) * 40, compare_alpha)
})

test_that("the shift is the Hodges-Lehmann estimate with its confidence interval", {
  ci <- shift_ci(1:7, 11:17)
  expect_equal(ci[["shift"]], 10)
  expect_true(ci[["lo"]] < 10 && ci[["hi"]] > 10)
  expect_true(all(is.na(shift_ci(1, 2:5))))
})

test_that("a tour per round opens the pages of 1m one after another in one session", {
  plan <- build_plan(
    data.frame(
      page = c("loadData", "overview", "groups", "about", "spatial"),
      dataset = c("1m", "1m", "1m", "1m", "cosmx")
    ),
    data.frame(action = character(), page = character()),
    c("1m", "cosmx")
  )
  t <- tour_pages(plan)
  expect_equal(t$dataset, "1m")
  expect_equal(t$pages, c("groups", "about")) # not Data info, not the page the Viewer opens on, not another dataset
  expect_null(tour_pages(plan[plan$page %in% c("loadData", "overview"), ]))
  s <- build_schedule(plan, 2L, list(candidate = t))
  tours <- s[s$kind == "tour", ]
  expect_equal(nrow(tours), 2L)
  expect_equal(tours$tour, c("groups,about", "groups,about"))
  expect_equal(tours$round, 1:2)
  expect_true(all(s$tour[s$kind != "tour"] == ""))
  # each tour comes after the pages of its round
  expect_equal(max(s$position[s$round == 1L]), tours$position[[1L]])
  expect_true("tour" %in% standard_visits)
})

test_that("a threefold speed-up of a short action is a difference, and three rounds cannot show one", {
  a <- run_of(rounds_of(
    "groups.group",
    c(300, 310, 320, 330, 340),
    "action",
    frame_ms = 50
  ))
  b <- run_of(
    rounds_of(
      "groups.group",
      c(100, 105, 110, 115, 120),
      "action",
      frame_ms = 50
    ),
    id = "B"
  )
  cmp <- compare_runs(a, b)
  expect_equal(cmp$table$change, "faster")
  expect_equal(cmp$table$resolution, 50) # the frames of the row itself
  a3 <- run_of(rounds_of("groups.group", c(300, 310, 320), "action"))
  b3 <- run_of(rounds_of("groups.group", c(100, 105, 110), "action"), id = "B")
  cmp3 <- compare_runs(a3, b3)
  expect_equal(cmp3$table$change, "too few rounds")
  expect_equal(cmp3$table$p, 0.1)
  expect_true(any(grepl("too few rounds: 1", compare_lines(cmp3, a3, b3))))
  # another metric is compared the same way, without the frame floor
  a$raw$r_peak_mib <- c(2000, 2001, 2002, 2003, 2004)
  b$raw$r_peak_mib <- c(2010, 2011, 2012, 2013, 2014)
  m <- compare_runs(a, b, metric = "r_peak_mib")
  expect_equal(m$table$change, "slower")
  expect_equal(m$table$resolution, 0)
  expect_true(any(grepl("A (MiB)", compare_lines(m, a, b), fixed = TRUE)))
  # a run without its observations cannot be tested
  a$raw <- NULL
  expect_equal(compare_runs(a, b)$table$change, "-")
})

test_that("runs made together are compared round by round, and one revision against itself is a noise check", {
  m <- c(
    contract = "blackbox-v8",
    platform = "windows",
    host = "h",
    cpu = "c",
    memory_measure = "m",
    plan_md5 = "p",
    fixtures_md5 = "f",
    version = "8.0.0",
    sha = "abc",
    pair_id = "20261113-100000_abc_abc"
  )
  a <- run_of(rounds_of("overview", c(500, 520, 540, 560, 580)), m)
  b <- run_of(rounds_of("overview", c(510, 525, 530, 570, 600)), m, id = "B")
  cmp <- compare_runs(a, b)
  expect_true(cmp$paired)
  expect_true(cmp$same_revision)
  expect_equal(cmp$table$change, "not resolved")
  expect_equal(
    c(cmp$table$round_delta_min, cmp$table$round_delta_max),
    c(-10, 20)
  )
  out <- compare_lines(cmp, a, b)
  expect_true(any(grepl("Noise check", out)))
  expect_true(any(grepl("made together", out)))
  expect_true(any(grepl("B - A per round", out, fixed = TRUE)))
  expect_true(any(grepl("0 of 1 tested rows marked", out, fixed = TRUE)))
  # different pair ids: not made together
  m2 <- m
  m2[["pair_id"]] <- "other"
  m2[["sha"]] <- "def"
  cmp2 <- compare_runs(
    a,
    run_of(rounds_of("overview", c(510, 525, 530, 570, 600)), m2, id = "B")
  )
  expect_false(cmp2$paired)
  expect_false(cmp2$same_revision)
  expect_true(is.na(cmp2$table$round_delta_min))
  # runs made alone carry an empty pair id
  m3 <- m
  m3[["pair_id"]] <- ""
  expect_false(
    compare_runs(
      run_of(rounds_of("overview", 1:5), m3),
      run_of(rounds_of("overview", 1:5), m3)
    )$paired
  )
})

test_that("runs from different machines or plans are labelled, not refused", {
  m <- c(
    contract = "blackbox-v5",
    platform = "windows",
    host = "h",
    cpu = "c",
    memory_measure = "m",
    plan_md5 = "p",
    fixtures_md5 = "f"
  )
  m2 <- m
  m2[["host"]] <- "other"
  m2[["plan_md5"]] <- "q"
  cmp <- compare_runs(run_of(obs("overview"), m), run_of(obs("overview"), m2))
  expect_setequal(cmp$differ, c("host", "plan_md5"))
  expect_true(any(grepl(
    "Not like for like",
    compare_lines(cmp, run_of(obs("overview"), m), run_of(obs("overview"), m2))
  )))
})

test_that("a run folder round-trips through read_run", {
  d <- tempfile()
  dir.create(d)
  utils::write.table(
    page_table(rbind(
      obs("overview"),
      obs("overview.zoom", "action", arg = "in")
    )),
    file.path(d, "pages.tsv"),
    sep = "\t",
    quote = FALSE,
    row.names = FALSE
  )
  utils::write.table(
    data.frame(key = c("version", "host"), value = c("5.4.0", "h")),
    file.path(d, "manifest.tsv"),
    sep = "\t",
    quote = FALSE,
    row.names = FALSE
  )
  r <- read_run(d)
  expect_equal(r$manifest[["version"]], "5.4.0")
  expect_equal(r$pages$arg, c("", "in"))
  expect_error(read_run(tempdir()), "not a run directory")
})

test_that("server busy time runs to the end of the work, across a short pause", {
  t <- seq(0, 10000, by = 250)
  cpu <- cumsum(c(
    0,
    ifelse(t[-1] <= 2000 | (t[-1] > 3000 & t[-1] <= 4000), 0.25, 0)
  ))
  expect_equal(busy_ms(t, cpu, 0, 10000, 0.05), 4000)
})

test_that("quiet needs every tree below its threshold", {
  t <- seq(0, 6000, by = 250)
  r <- cumsum(c(0, rep(0, length(t) - 1L)))
  ch <- cumsum(c(0, ifelse(t[-1] <= 3000, 0.25, 0.01)))
  expect_equal(quiet_from(t, cbind(r, ch), c(0.05, 0.25)), 3000)
})

test_that("visual completion is the first frame that already looks final", {
  v <- visual_from_similarity(
    c(100, 200, 300, 400),
    c(0.5, 0.95, 1, 1),
    t_click = 0
  )
  expect_equal(v$visual_complete_ms, 300)
  expect_equal(v$visual_90_ms, 200)
})

test_that("frames are captured by screenshot unless PERF_CAPTURE asks for a screencast", {
  expect_equal(capture_mode(""), "screenshot")
  expect_equal(capture_mode("screenshot"), "screenshot")
  expect_equal(capture_mode("screencast"), "screencast")
  expect_error(capture_mode("video"), "PERF_CAPTURE")
})

test_that("a screencast frame stays on screen until the next one: irregular frames give the same metrics", {
  # the screen at the click (sent when the screencast started, 120 ms before), then only the changes
  t <- c(-120, 40, 55, 900, 950)
  sim <- c(0.2, 0.5, 0.5, 0.97, 1)
  v <- visual_from_similarity(t, sim, t_click = 0)
  expect_equal(v$visual_complete_ms, 950)
  expect_equal(v$visual_90_ms, 900)
  # one change, 700 ms after the click, and nothing after it: complete when it came, however long it stays
  v <- visual_from_similarity(c(-50, 700), c(0.3, 1), t_click = 0)
  expect_equal(c(v$visual_complete_ms, v$visual_90_ms), c(700, 700))
  # a frame that repeats the final screen is not a change
  v <- visual_from_similarity(
    c(-50, 300, 310, 2000),
    c(0.3, 1, 1, 1),
    t_click = 0
  )
  expect_equal(v$visual_complete_ms, 300)
  # nothing changed after the click: only the screen at the click, which already is the final screen
  v <- visual_from_similarity(-80, 1, t_click = 0)
  expect_equal(c(v$visual_complete_ms, v$visual_90_ms), c(0, 0))
  # no frame at all
  expect_true(is.na(
    visual_from_similarity(numeric(), numeric(), 0)$visual_complete_ms
  ))
})

test_that("an observation's frames start with the one on screen at the click", {
  expect_equal(frames_in_window(c(-900, -500, -100, 50, 300), 0), 3:5)
  expect_equal(frames_in_window(c(-100, 0, 50), 0), 2:3) # a frame at the click is the screen at the click
  expect_equal(frames_in_window(c(20, 50), 0), 1:2) # no frame before the click: all of them
  expect_equal(frames_in_window(-300, 0), 1L)
  expect_length(frames_in_window(numeric(), 0), 0L)
})

test_that("frame_ms is the median interval of the frames after the click", {
  expect_equal(frame_interval_ms(c(-2000, 40, 90, 140, 200), 0), 50) # the frame before the click does not count
  expect_equal(frame_interval_ms(c(110, 230, 340), 0), 115) # screenshots: all after the click, as before
  expect_true(is.na(frame_interval_ms(c(-100, 500), 0)))
  expect_true(is.na(frame_interval_ms(numeric(), NA_real_)))
})

test_that("pixel similarity is the share of identical pixels, and 0 for frames of another size", {
  a <- array(0, c(4, 5, 3))
  b <- a
  b[1, 1, 2] <- 1
  b[2, 2, 3] <- 0.5
  expect_equal(pixel_similarity(a, a), 1)
  expect_equal(pixel_similarity(a, b), 1 - 2 / 20)
  expect_equal(pixel_similarity(a, array(0, c(4, 6, 3))), 0)
  # an alpha layer does not count
  a4 <- array(0, c(2, 2, 4))
  b4 <- a4
  b4[1, 1, 4] <- 1
  expect_equal(pixel_similarity(a4, b4), 1)
})

test_that("with a screencast a first plot that stays on screen counts without a second frame", {
  # screenshots: two frames in a row, a frame alone never counts
  expect_false(frame_accepted(c(FALSE, TRUE), 2L, c(0, 100), t_end = 5000))
  expect_true(frame_accepted(c(TRUE, TRUE), 1L))
  # screencast: the last frame shows the plot and stayed on screen until the capture stopped
  expect_true(frame_accepted(
    c(FALSE, TRUE),
    2L,
    c(0, 100),
    t_end = 5000,
    hold_ms = 100
  ))
  expect_equal(
    first_accepted_frame(
      c(FALSE, TRUE),
      c(0, 100),
      t_end = 5000,
      hold_ms = 100
    ),
    2L
  )
  # a flash replaced 30 ms later does not count; one that stayed 150 ms does
  expect_false(frame_accepted(
    c(TRUE, FALSE),
    1L,
    c(0, 30),
    t_end = 5000,
    hold_ms = 100
  ))
  expect_true(frame_accepted(
    c(TRUE, FALSE),
    1L,
    c(0, 150),
    t_end = 5000,
    hold_ms = 100
  ))
  expect_equal(
    first_accepted_frame(
      c(FALSE, TRUE, FALSE, TRUE, NA),
      c(0, 10, 40, 60, 200),
      t_end = 1000,
      hold_ms = 100
    ),
    4L
  )
  # the last frame without the end of the capture cannot be held
  expect_false(frame_accepted(TRUE, 1L, 0, hold_ms = 100))
  expect_false(frame_accepted(c(TRUE, TRUE), 3L))
})

test_that("runs captured in different ways are labelled; a manifest without the mode took screenshots", {
  m <- c(
    contract = "blackbox-v9",
    platform = "windows",
    host = "h",
    cpu = "c",
    memory_measure = "m",
    plan_md5 = "p",
    fixtures_md5 = "f"
  )
  sc <- c(m, capture = "screencast")
  shot <- c(m, capture = "screenshot")
  expect_equal(
    compare_runs(
      run_of(obs("overview"), m),
      run_of(obs("overview"), sc)
    )$differ,
    "capture"
  )
  expect_length(
    compare_runs(
      run_of(obs("overview"), m),
      run_of(obs("overview"), shot)
    )$differ,
    0L
  )
})

test_that("plot legends use the version, adding the date and then the time only when needed", {
  expect_equal(
    run_labels(
      c("5.4.0", "5.5.0"),
      c("2026-10-29T20:54:09+0100", "2026-10-29T22:22:17+0100")
    ),
    c("5.4.0", "5.5.0")
  )
  expect_equal(
    run_labels(
      c("5.5.0", "5.4.0", "5.5.0", "5.5.0"),
      c(
        "2026-10-29T22:22:17+0100",
        "2026-10-29T20:54:09+0100",
        "2026-10-29T23:59:28+0100",
        "2026-10-30T09:00:00+0100"
      )
    ),
    c(
      "5.5.0 (2026-10-29 22:22)",
      "5.4.0",
      "5.5.0 (2026-10-29 23:59)",
      "5.5.0 (2026-10-30)"
    )
  )
})

test_that("several runs are drawn in one figure, by version then date", {
  m <- function(v, t) c(version = v, started = t)
  runs <- list(
    run_of(
      rbind(
        obs("overview", visual = 900),
        obs("overview.zoom", "action", visual = 20)
      ),
      m("5.5.0", "2026-10-29T22:00:00+0100")
    ),
    run_of(
      obs("overview", visual = 2000),
      m("5.4.0", "2026-10-29T23:00:00+0100")
    )
  )
  expect_equal(
    vapply(order_runs(runs), function(r) r$manifest[["version"]], ""),
    c("5.4.0", "5.5.0")
  )
  f <- tempfile(fileext = ".pdf")
  res <- plot_runs(runs, f, family = "sans")
  expect_true(file.exists(res[["pdf"]]) && file.exists(res[["png"]]))
  expect_equal(round(as.numeric(res[["width_mm"]]), 1), 170)
  # eight runs do not fit 225 mm in one column: two columns, still at most 225 mm
  many <- lapply(1:8, function(i) {
    run_of(
      rbind(
        obs("overview", visual = 900 + i),
        obs("overview.zoom", "action", visual = 20),
        obs("groups", visual = 500),
        obs("groups.group", "action"),
        obs("about"),
        obs("trekker")
      ),
      m("5.5.0", sprintf("2026-10-%02dT10:00:00+0100", i))
    )
  })
  big <- plot_runs(many, tempfile(fileext = ".pdf"), family = "sans")
  expect_lte(as.numeric(big[["height_mm"]]), 225)
  expect_error(
    plot_runs(
      runs,
      tempfile(fileext = ".pdf"),
      metric = "nope",
      family = "sans"
    ),
    "no values"
  )
  expect_true(file.exists(plot_runs(
    runs,
    tempfile(fileext = ".pdf"),
    family = "sans",
    threshold = c(100, 1000)
  )[["pdf"]]))
  expect_true(file.exists(plot_runs(
    runs,
    tempfile(fileext = ".pdf"),
    family = "sans",
    threshold = NULL
  )[["pdf"]]))
})

test_that("rows show page and action names, not ids", {
  expect_equal(
    row_names(
      c(
        "overview",
        "overview.colour_by",
        "geneExpression.genes12",
        "newPage",
        "x.new"
      ),
      c(TRUE, FALSE, FALSE, TRUE, FALSE)
    ),
    c("Projection", "Change colouring", "Show 12 genes", "newPage", "new")
  )
  expect_true(all(tsv("coverage.tsv")$page %in% names(PAGE_NAMES)))
  expect_true(all(
    sub("^[^.]*[.]", "", tsv("actions.tsv")$action) %in% names(ACTION_NAMES)
  ))
})

test_that("rows split into columns keep a page with its actions", {
  is_page <- c(TRUE, FALSE, FALSE, TRUE, FALSE, TRUE, TRUE, FALSE)
  col <- split_rows(is_page, 2L)
  expect_equal(col[[1L]], 1L)
  expect_equal(col[[length(col)]], 2L)
  block <- cumsum(is_page)
  expect_true(all(tapply(col, block, function(x) length(unique(x))) == 1L))
  expect_equal(split_rows(is_page, 1L), rep(1L, 8L))
})

test_that("ink is what differs from the element's own background", {
  blank <- array(1, c(40, 40, 3))
  expect_equal(ink_fraction(blank), 0)
  dots <- blank
  dots[1:4, 1:10, ] <- 0 # 40 black pixels of 1600: dark
  expect_equal(ink_fraction(dots), 40 / 1600)
  red <- blank
  red[1:10, 1:10, 2:3] <- 0 # 100 saturated red pixels
  expect_equal(ink_fraction(red), 100 / 1600)
  pale <- blank
  pale[1:10, 1:10, ] <- 0.9 # light grey: close to the background, no ink
  expect_equal(ink_fraction(pale), 0)
  on_black <- array(0, c(40, 40, 3))
  on_black[1:10, 1:10, 1] <- 1 # the most frequent colour is the background, whatever it is
  expect_equal(ink_fraction(on_black), 100 / 1600) # red on black: coloured
  white_on_black <- array(0, c(40, 40, 3))
  white_on_black[1:10, 1:10, ] <- 1
  expect_equal(ink_fraction(white_on_black), 0) # white is neither dark nor coloured (as in the tool comparison)
})

test_that("the first plot is the first of two frames in a row that show it", {
  expect_equal(first_accepted_frame(c(FALSE, TRUE, TRUE, TRUE)), 2L)
  expect_equal(first_accepted_frame(c(TRUE, FALSE, FALSE, TRUE, TRUE)), 4L) # a lone frame does not count
  expect_true(is.na(first_accepted_frame(c(FALSE, TRUE, FALSE, TRUE))))
  expect_true(is.na(first_accepted_frame(TRUE)))
  expect_true(is.na(first_accepted_frame(logical())))
})

test_that("a frame shows the plot when the element is big enough and has enough ink", {
  img <- array(1, c(100, 120, 3))
  img[40:60, 50:70, ] <- 0 # 441 of 400 * 300 px element: > 1 %
  expect_true(
    plot_shown(img, c(10, 10, 300, 400) / 4, scale = 4)$shows == FALSE
  ) # element 75 x 100 CSS px: too small
  big <- array(1, c(1000, 1000, 3))
  big[100:300, 100:300, 3] <- 0 # yellow square
  r <- plot_shown(big, c(50, 50, 600, 600), scale = 1)
  expect_true(r$shows)
  expect_equal(r$ink, 201 * 201 / (600 * 600), tolerance = 1e-3)
  expect_false(
    plot_shown(array(1, c(1000, 1000, 3)), c(50, 50, 600, 600))$shows
  ) # empty
  expect_false(plot_shown(big, c(2000, 2000, 600, 600))$shows) # off screen
  # a quarter-size screenshot (scale 0.25) is cropped by the same CSS rectangle
  small <- array(1, c(250, 250, 3))
  small[25:75, 25:75, 3] <- 0
  expect_true(plot_shown(small, c(50, 50, 600, 600), scale = 0.25)$shows)
})

test_that("a page with first_plot also gets two sessions of its own, after its page: nothing kept, then a later start", {
  cov <- data.frame(
    page = c("a", "b"),
    dataset = "x",
    first_plot = c("yes", ""),
    stringsAsFactors = FALSE
  )
  plan <- build_plan(cov, data.frame(action = "a.go", page = "a"), "x")
  expect_equal(plan$first_plot, c(TRUE, FALSE))
  s <- build_schedule(plan, 2L)
  expect_equal(s$kind, rep(c("page", "first_start", "first_plot", "page"), 2L))
  expect_equal(s$page, rep(c("a", "a", "a", "b"), 2L))
  expect_equal(s$actions, rep(c("a.go", "", "", ""), 2L))
  expect_equal(s$position, 1:8)
  expect_equal(s$round, rep(1:2, each = 4L))
  expect_equal(unique(s$revision), "candidate")
  expect_false(any(
    build_plan(
      data.frame(page = "a", dataset = "x"),
      data.frame(action = character(), page = character()),
      "x"
    )$first_plot
  ))
  expect_true(all(start_visits %in% standard_visits))
})

test_that("two revisions measured in one run take turns, and each goes first equally often", {
  cov <- data.frame(
    page = c("a", "b"),
    dataset = "x",
    first_plot = c("yes", ""),
    stringsAsFactors = FALSE
  )
  plan <- build_plan(
    cov,
    data.frame(action = character(), page = character()),
    "x"
  )
  s <- build_schedule(list(candidate = plan, baseline = plan), 2L)
  expect_equal(nrow(s), 2L * nrow(build_schedule(plan, 2L)))
  # the two sessions of one page, kind and round are next to each other
  block <- paste(s$round, s$page, s$kind)
  expect_true(all(block[c(TRUE, FALSE)] == block[c(FALSE, TRUE)]))
  expect_true(all(s$revision[c(TRUE, FALSE)] != s$revision[c(FALSE, TRUE)]))
  first <- s$revision[c(TRUE, FALSE)][
    !duplicated(paste(s$round, s$page)[c(TRUE, FALSE)])
  ] # who opens each page of each round
  expect_equal(sum(first == "candidate"), sum(first == "baseline"))
  # each revision has the sessions it would have alone
  alone <- build_schedule(plan, 2L)
  for (rv in c("candidate", "baseline")) {
    expect_equal(
      paste(s$round, s$page, s$kind)[s$revision == rv],
      paste(alone$round, alone$page, alone$kind)
    )
  }
  # a page only one revision can measure (its demo CRB is missing in the other) is measured for that one alone
  only <- build_schedule(
    list(candidate = plan, baseline = plan[plan$page == "a", ]),
    1L
  )
  expect_equal(only$revision[only$page == "b"], "candidate")
})

test_that("the shipped plan times the first plot of the projection, and the hook can open it", {
  plan <- build_plan(
    tsv("coverage.tsv"),
    tsv("actions.tsv"),
    tsv("fixtures.tsv")$name,
    c("example", "demo_trekker")
  )
  expect_equal(plan$page[plan$first_plot], "overview")
  expect_equal(standard_contract, "blackbox-v10")
  expect_true("first_plot_ms" %in% standard_metrics)
  hook <- paste(
    readLines(file.path("..", "scripts", "pages", "hook.js")),
    collapse = "
"
  )
  expect_true(grepl("cb.fpStep", hook, fixed = TRUE))
  expect_true(grepl(standard_contract, hook, fixed = TRUE))
})

test_that("first_plot rows sit under their page, named by what they time", {
  raw <- rbind(
    obs("overview", "cold", 600),
    obs("overview", "first_plot", 3000, first_plot_ms = 2500),
    obs("overview", "first_start", 5000, first_plot_ms = 4200),
    obs("overview.zoom", "action", 100)
  )
  pages <- page_table(raw)
  expect_equal(pages$visit, c("cold", "first_start", "first_plot", "action"))
  expect_equal(pages$first_plot_ms[pages$visit == "first_plot"], 2500)
  expect_equal(pages$first_plot_ms[pages$visit == "first_start"], 4200)
  expect_equal(
    row_names(
      c("overview", "overview", "overview", "overview.zoom"),
      c(TRUE, FALSE, FALSE, FALSE),
      c("cold", "first_start", "first_plot", "action")
    ),
    c("Projection", "From page load, nothing kept", "From page load", "Zoom")
  )
  out <- tempfile(fileext = ".md")
  write_summary(
    out,
    list(
      version = "1",
      run_id = "r",
      ref = "HEAD",
      sha = "s",
      rounds = 1,
      sessions = 1,
      failed = 0,
      datasets = "1m",
      host = "h",
      os = "o",
      cpu = "c",
      r_version = "R",
      chrome = "c",
      renderer = "g",
      uncovered = character()
    ),
    pages
  )
  s <- readLines(out)
  expect_true(any(grepl("First plot (ms)", s, fixed = TRUE)))
  expect_true(any(grepl("| overview | first_plot | 1m |", s, fixed = TRUE)))
  expect_true(any(grepl("| overview | first_start | 1m |", s, fixed = TRUE)))
})

test_that("a summary says which run it was measured with, and how busy the host was", {
  out <- tempfile(fileext = ".md")
  write_summary(
    out,
    list(
      version = "1",
      run_id = "r",
      ref = "HEAD",
      sha = "s",
      rounds = 5,
      sessions = 1,
      failed = 0,
      datasets = "1m",
      host = "h",
      os = "o",
      cpu = "c",
      r_version = "R",
      chrome = "c",
      renderer = "g",
      uncovered = character(),
      pair = "cerebronexus-1_x_base",
      pair_role = "this run is the candidate",
      host_load = "median 4.0 % CPU"
    ),
    page_table(obs("overview"))
  )
  s <- readLines(out)
  expect_true(any(grepl(
    "Measured together with `cerebronexus-1_x_base` (this run is the candidate)",
    s,
    fixed = TRUE
  )))
  expect_true(any(grepl(
    "Host before the sessions: median 4.0 % CPU",
    s,
    fixed = TRUE
  )))
})

test_that("a figure draws the first-plot row under its page, for either metric", {
  m <- c(version = "5.5.0", started = "2026-10-29T22:00:00+0100")
  r <- run_of(
    rbind(
      obs("overview", visual = 600),
      obs("overview", "first_plot", 3000, first_plot_ms = 2500),
      obs("overview.zoom", "action", visual = 100)
    ),
    m
  )
  expect_true(file.exists(plot_runs(
    list(r),
    tempfile(fileext = ".pdf"),
    family = "sans"
  )[["pdf"]]))
  expect_true(file.exists(plot_runs(
    list(r),
    tempfile(fileext = ".pdf"),
    metric = "first_plot_ms",
    family = "sans"
  )[["pdf"]]))
})

test_that("figure rows that only a later run has stay under their page", {
  k <- function(page, visit) paste(page, visit, sep = "\r")
  keys <- c(
    k("overview", "cold"),
    k("overview.zoom", "action"),
    k("groups", "cold"),
    k("trekker", "cold"),
    k("overview", "first_plot"),
    k("groups", "tour")
  )
  expect_equal(order_rows(keys), keys[c(1, 2, 5, 3, 6, 4)])
  # a page whose own row comes later in the list still heads its rows
  expect_equal(
    order_rows(c(k("groups.group", "action"), k("groups", "cold"))),
    c(k("groups", "cold"), k("groups.group", "action"))
  )
})

test_that("the table actions fall back when the data set has one table", {
  hook <- paste(
    readLines(file.path("..", "scripts", "pages", "hook.js")),
    collapse = "\n"
  )
  expect_match(hook, "'marker_genes_table_select_group_level'", fixed = TRUE)
  expect_match(hook, "'extra_material_table_number_formatting')", fixed = TRUE)
})

test_that("runs of different contracts are refused, not compared", {
  m <- c(contract = "blackbox-v10", version = "8.5.7")
  old <- c(contract = "blackbox-v7", version = "8.0.0")
  expect_error(
    compare_runs(run_of(obs("overview"), old), run_of(obs("overview"), m)),
    "not comparable"
  )
  expect_error(
    compare_runs(
      run_of(obs("overview"), c(version = "8.0.0")),
      run_of(obs("overview"), m)
    ),
    "not comparable"
  )
})

test_that("start rows are compared from the launch of R, and the initial visit is not compared", {
  starts <- function(visual, start) {
    do.call(
      rbind,
      lapply(seq_along(visual), function(r) {
        obs(
          "overview",
          "first_start",
          visual[[r]],
          round = r,
          start_plot_ms = start[[r]]
        )
      })
    )
  }
  a <- run_of(rbind(
    starts(c(2000, 2010, 2020, 2030, 2040), c(7700, 7710, 7720, 7730, 7740)),
    rounds_of("loadData", c(700, 710, 720, 730, 740), "initial")
  ))
  # from the page load B looks slower; from the launch of R it is faster
  b <- run_of(
    rbind(
      starts(c(3100, 3110, 3120, 3130, 3140), c(3700, 3710, 3720, 3730, 3740)),
      rounds_of("loadData", c(1600, 1610, 1620, 1630, 1640), "initial")
    ),
    id = "B"
  )
  cmp <- compare_runs(a, b)
  t <- cmp$table
  expect_equal(t$change[t$visit == "first_start"], "faster")
  expect_equal(t$a[t$visit == "first_start"], 7720)
  expect_match(t$note[t$visit == "first_start"], "start_plot_ms")
  expect_equal(t$change[t$visit == "initial"], "not comparable")
  expect_equal(cmp$tested, 1L)
  # another metric is taken as asked, on every row
  expect_equal(compare_metric("first_start", "first_plot_ms"), "first_plot_ms")
  expect_equal(compare_metric("cold"), "visual_complete_ms")
})

test_that("a figure shows runs of the current contract, and several only when measured together", {
  m <- function(v, pair = "p1", contract = standard_contract) {
    c(
      version = v,
      started = "2026-11-30T01:06:03+0100",
      contract = contract,
      pair_id = pair
    )
  }
  one <- run_of(obs("overview"), m("8.5.7"))
  expect_silent(check_figure_runs(list(one)))
  expect_silent(check_figure_runs(list(
    one,
    run_of(obs("overview"), m("8.0.0"))
  )))
  expect_error(
    check_figure_runs(list(run_of(
      obs("overview"),
      m("8.0.0", contract = "blackbox-v7")
    ))),
    "current contract"
  )
  expect_error(
    check_figure_runs(list(
      one,
      run_of(obs("overview"), m("8.0.0", pair = "p2"))
    )),
    "measured together"
  )
  expect_error(
    check_figure_runs(list(
      one,
      run_of(obs("overview"), m("8.0.0", pair = ""))
    )),
    "measured together"
  )
})

test_that("a figure leaves out the initial visit, times start rows from R and draws values below one frame open", {
  r <- run_of(
    rbind(
      obs("loadData", "initial", 1600, frame_ms = 90),
      obs("overview", visual = 600, frame_ms = 90),
      obs("overview", "first_start", 3100, start_plot_ms = 3700, frame_ms = 90),
      obs("overview.zoom", "action", visual = 7, frame_ms = 90)
    ),
    c(version = "8.5.7", started = "2026-11-30T01:06:03+0100")
  )
  f <- tempfile(fileext = ".pdf")
  expect_true(file.exists(plot_runs(list(r), f, family = "sans")[["pdf"]]))
  expect_equal(
    row_names("overview", FALSE, "first_start", from_start = TRUE),
    "From R start, nothing kept"
  )
})
