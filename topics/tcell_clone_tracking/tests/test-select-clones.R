# Rules of scripts/select_clones.R on small synthetic tables.
#   Rscript -e 'testthat::test_dir("topics/tcell_clone_tracking/tests")'

source(file.path(testthat::test_path(), "..", "scripts", "select_clones.R"))

counts <- function(...) {
  rows <- list(...)
  out <- do.call(
    rbind,
    lapply(rows, function(r) {
      data.frame(
        patient = r[[1]],
        CTaa = r[[2]],
        T = r[[3]],
        N = r[[4]],
        P = r[[5]],
        L = 0L,
        stringsAsFactors = FALSE
      )
    })
  )
  out[c("T", "N", "P", "L")] <- lapply(out[c("T", "N", "P", "L")], as.integer)
  out
}

test_that("a patient needs CD8 TCR cells at T, N and P", {
  x <- counts(
    list("p1", "A_B", 20, 0, 6),
    list("p1", "C_D", 1, 1, 0),
    list("p2", "E_F", 30, 0, 9) # no N cell at all
  )
  expect_equal(eligible_patients(x), "p1")
  expect_equal(select_primary(x)$patient, "p1")
})

test_that("the blood threshold k is inclusive", {
  base <- list(list("p1", "X_Y", 1, 1, 1))
  at_k <- do.call(counts, c(base, list(list("p1", "A_B", 20, 0, K_BLOOD))))
  below <- do.call(
    counts,
    c(base, list(list("p1", "A_B", 20, 0, K_BLOOD - 1L)))
  )
  expect_equal(select_primary(at_k)$CTaa, "A_B")
  expect_equal(nrow(select_primary(below)), 0L)
})

test_that("only the patient's top T clone can be chosen", {
  # The second-largest T clone has blood cells, the largest has not: no clone.
  x <- counts(list("p1", "A_B", 20, 1, 0), list("p1", "C_D", 19, 1, 9))
  expect_equal(nrow(select_primary(x)), 0L)
})

test_that("ties go to the largest T count, then patient, then CTaa", {
  x <- counts(
    list("p2", "A_B", 25, 1, 5),
    list("p1", "Z_Z", 25, 1, 7),
    list("p1", "C_D", 25, 0, 5),
    list("p3", "E_F", 24, 1, 50)
  )
  chosen <- select_primary(x)
  expect_equal(chosen$patient, "p1")
  expect_equal(chosen$CTaa, "C_D")
})

test_that("no clone is chosen when no rule is met", {
  x <- counts(list("p1", "A_B", 3, 1, 1))
  expect_equal(nrow(select_primary(x)), 0L)
})

test_that("the control clone has no N or P cell and at least the minimum T count", {
  x <- counts(
    list("p1", "A_B", 40, 2, 9),
    list("p1", "C_D", 30, 0, 1), # seen in blood
    list("p1", "E_F", CONTROL_MIN_T, 0, 0),
    list("p1", "G_H", CONTROL_MIN_T, 0, 0),
    list("p1", "I_J", CONTROL_MIN_T - 1L, 0, 0)
  )
  expect_equal(select_control(x, "p1")$CTaa, "E_F")
  expect_equal(
    nrow(select_control(x[x$CTaa != "E_F" & x$CTaa != "G_H", ], "p1")),
    0L
  )
})

test_that("clones use the first alpha and beta chain and count CD8 cells only", {
  meta <- data.frame(
    cellID = c("c1", "c2", "c3", "c4"),
    dataset.old = "d",
    cellID.uniq = c("u1", "u2", "u3", "u4"),
    patient.uid = "p1",
    loc = c("T", "T", "P", "T"),
    stype = c("CD8", "CD8", "CD8", "CD4"),
    meta.cluster = "m",
    stringsAsFactors = FALSE
  )
  tcr <- data.frame(
    Cell_Name = c("c1", "c2", "c3", "c4"),
    dataset.old = "d",
    CDR3.A1 = c("AA1", NA, "AA1", "AA1"),
    CDR3.A2 = c("AA9", "AA1", NA, NA),
    CDR3.B1 = c("BB1", "BB1", "BB1", "BB1"),
    CDR3.B2 = NA,
    Identifier.A1 = c("V_x_J", NA, "V_x_J", "V_x_J"),
    Identifier.A2 = c("V_y_J", "V_x_J", NA, NA),
    Identifier.B1 = "V_z_J",
    Identifier.B2 = NA,
    stringsAsFactors = FALSE
  )
  clones <- clone_table(tcr, meta)
  expect_equal(unique(clones$CTaa), "AA1_BB1")
  x <- clone_counts(clones)
  expect_equal(x$T, 2L) # the CD4 cell is not counted
  expect_equal(x$P, 1L)
})

test_that("a TCR cell name that is not unique in the cell table maps to no cell", {
  meta <- data.frame(
    cellID = c("c1", "c1"),
    dataset.old = "d",
    cellID.uniq = c("u1", "u2"),
    stringsAsFactors = FALSE
  )
  tcr <- data.frame(
    Cell_Name = "c1",
    dataset.old = "d",
    stringsAsFactors = FALSE
  )
  expect_true(is.na(tcr_cell_ids(tcr, meta)))
})
