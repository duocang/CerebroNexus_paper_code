library(testthat)

shared <- normalizePath(
  file.path(dirname(normalizePath("test-revision.R", mustWork = FALSE)), ".."),
  winslash = "/",
  mustWork = FALSE
)
if (!file.exists(file.path(shared, "revision.R"))) {
  shared <- normalizePath("topics/_shared", winslash = "/", mustWork = TRUE)
}
source(file.path(shared, "revision.R"))

test_that("missing --ref fails when CNX_RESOLVED_SHA is unset", {
  withr::with_envvar(c(CNX_RESOLVED_SHA = "", CNX_RESOLVED_REF = ""), {
    expect_error(
      resolve_cerebronexus(NULL),
      "--ref <branch\\|tag\\|sha> is required"
    )
    expect_error(
      resolve_cerebronexus(""),
      "--ref <branch\\|tag\\|sha> is required"
    )
  })
})

test_that("CNX_RESOLVED_SHA is honored once resolved for a batch run", {
  skip_if(!nzchar(Sys.getenv("CEREBRONEXUS_REPO")), "CEREBRONEXUS_REPO not set")
  repo <- cnx_repo_from_env()
  skip_if(
    !dir.exists(file.path(repo, ".git")) &&
      !file.exists(file.path(repo, ".git")),
    "no local CerebroNexus repo"
  )
  head_sha <- cnx_git(repo, c("rev-parse", "HEAD"))$out[[1L]]
  withr::with_envvar(
    c(CNX_RESOLVED_SHA = head_sha, CNX_RESOLVED_REF = "master"),
    {
      info <- resolve_cerebronexus(NULL, repo = repo, allow_dirty = TRUE)
      expect_identical(info$sha, head_sha)
      expect_identical(info$ref, "master")
      expect_match(info$version, "^[0-9]+\\.[0-9]+\\.[0-9]+$")
    }
  )
})

test_that("worktree dirty check catches uncommitted edits in a checked-out branch worktree", {
  tmp <- tempfile("cnx-wt-test-")
  main_repo <- file.path(tmp, "main")
  wt_dir <- file.path(tmp, "wt-feat")
  dir.create(main_repo, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE, force = TRUE), add = TRUE)

  git <- function(d, ...) {
    system2("git", c("-C", d, ...), stdout = FALSE, stderr = FALSE)
  }
  git(main_repo, "init", "-q")
  git(main_repo, "config", "user.email", "test@example.com")
  git(main_repo, "config", "user.name", "Test")
  writeLines(
    c("Package: CerebroNexus", "Version: 8.9.0"),
    file.path(main_repo, "DESCRIPTION")
  )
  git(main_repo, "add", "DESCRIPTION")
  git(main_repo, "commit", "-q", "-m", "init")
  git(main_repo, "worktree", "add", "-q", "-b", "feat/test-branch", wt_dir)

  withr::with_envvar(c(CNX_RESOLVED_SHA = "", CNX_ALLOW_DIRTY = ""), {
    clean_info <- resolve_cerebronexus("feat/test-branch", repo = main_repo)
    expect_false(clean_info$dirty)
    expect_identical(clean_info$version, "8.9.0")

    # Modify tracked file inside the worktree (main_repo remains clean!)
    writeLines(
      c("Package: CerebroNexus", "Version: 8.9.1"),
      file.path(wt_dir, "DESCRIPTION")
    )
    expect_error(
      resolve_cerebronexus(
        "feat/test-branch",
        repo = main_repo,
        allow_dirty = FALSE
      ),
      "has uncommitted changes in worktree"
    )
    dirty_info <- resolve_cerebronexus(
      "feat/test-branch",
      repo = main_repo,
      allow_dirty = TRUE
    )
    expect_true(dirty_info$dirty)
    # A literal commit hash bypasses branch worktree check
    sha_info <- resolve_cerebronexus(
      clean_info$sha,
      repo = main_repo,
      allow_dirty = FALSE
    )
    expect_false(sha_info$dirty)
  })
})

test_that("format_run_id sorts chronologically and marks tags/dirty/partial", {
  t1 <- as.POSIXct("2026-11-29 05:56:52", tz = "UTC")
  t2 <- as.POSIXct("2026-11-29 14:10:00", tz = "UTC")
  id1 <- format_run_id(
    "8.5.7",
    "58427f08ee3cfd9bb03024d46aef222faa797a24",
    timestamp = t1
  )
  id2 <- format_run_id(
    "8.10.0",
    "abcdef0123456789abcdef0123456789abcdef01",
    timestamp = t2,
    dirty = TRUE,
    partial = TRUE
  )
  expect_identical(id1, "20261129-055652_8.5.7_58427f0")
  expect_identical(id2, "20261129-141000_8.10.0_abcdef0_dirty_partial")
  expect_lt(id1, id2) # 8.10.0 after 8.5.7 sorts AFTER it because timestamp leads!
})
