# Read the plot inputs from the CRB the Viewer shows, and check that it agrees
# cell by cell with what select_clones.R computed from the published tables.
#
#   Rscript scripts/prepare_inputs.R <prepared-dir> <data-dir> <inputs-dir>
#
# <prepared-dir> holds cerebro_tcell_pancancer.{crb,h5,immune.qs2}; it is read
# with the CerebroNexus of the locked commit (first in R_LIBS, see run.sh).
# Writes <inputs-dir>/tcell.rds and <data-dir>/crb_checks.csv; stops on any
# disagreement.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 3L) {
  stop(
    "Usage: prepare_inputs.R <prepared-dir> <data-dir> <inputs-dir>",
    call. = FALSE
  )
}
prepared <- args[[1]]
data_dir <- args[[2]]
inputs <- args[[3]]
dir.create(inputs, recursive = TRUE, showWarnings = FALSE)

suppressPackageStartupMessages(library(CerebroNexus))
message(
  "CerebroNexus ",
  packageVersion("CerebroNexus"),
  " from ",
  find.package("CerebroNexus")
)
crb <- file.path(prepared, "cerebro_tcell_pancancer.crb")
object <- readCerebro(crb)
cells <- object$getCellNames()
meta <- object$getMetaData()
umap <- object$getProjection("harmony_umap")
trajectory <- object$getTrajectory(
  "published_pseudotime",
  "CD8_T_exhaustion_continuum"
)$meta
immune <- qs2::qs_read(file.path(
  prepared,
  "cerebro_tcell_pancancer.immune.qs2"
))

selected <- utils::read.csv(
  file.path(data_dir, "selected_clones.csv"),
  stringsAsFactors = FALSE
)
patient <- unique(selected$patient)
stopifnot(length(patient) == 1L)

checks <- list()
check <- function(what, observed, expected) {
  ok <- isTRUE(all.equal(
    observed,
    expected,
    check.attributes = FALSE,
    tolerance = 1e-12
  ))
  checks[[length(checks) + 1L]] <<- data.frame(
    check = what,
    observed = paste(format(observed), collapse = " "),
    expected = paste(format(expected), collapse = " "),
    ok = ok
  )
  if (!ok) message("MISMATCH: ", what)
}

check("cells in the CRB", length(cells), 397810L)
check("cells on the CD8 trajectory", nrow(trajectory), 159858L)
repertoire <- do.call(
  rbind,
  lapply(names(immune), function(sample) {
    data.frame(
      sample = sample,
      barcode = immune[[sample]]$barcode,
      CTaa = immune[[sample]]$CTaa,
      stringsAsFactors = FALSE
    )
  })
)

clone <- list()
for (index in seq_len(nrow(selected))) {
  role <- selected$role[[index]]
  ref <- readLines(file.path(
    data_dir,
    sprintf("reference_barcodes_%s.txt", role)
  ))
  pt <- utils::read.csv(
    file.path(data_dir, sprintf("pseudotime_%s.csv", role)),
    stringsAsFactors = FALSE,
    colClasses = c(site = "character")
  )
  check(
    paste(role, "barcodes found in the CRB"),
    sum(ref %in% cells),
    length(ref)
  )
  rows <- match(ref, cells)
  check(
    paste(role, "patient"),
    unique(as.character(meta$patient[rows])),
    patient
  )
  check(paste(role, "lineage"), unique(as.character(meta$lineage[rows])), "CD8")
  check(
    paste(role, "tissue site per cell"),
    as.character(meta$tissue_site[rows]),
    pt$site[match(ref, pt$barcode)]
  )
  check(
    paste(role, "meta-cluster per cell"),
    as.character(meta$meta_cluster[rows]),
    pt$meta_cluster[match(ref, pt$barcode)]
  )
  check(
    paste(role, "cd8_dpt per cell"),
    meta$cd8_dpt[rows],
    pt$cd8_dpt[match(ref, pt$barcode)]
  )
  check(
    paste(role, "trajectory pseudotime per cell"),
    trajectory$pseudotime[match(ref, rownames(trajectory))],
    pt$pseudotime[match(ref, pt$barcode)]
  )
  # The repertoire file gives every reference cell the selected CTaa, in the
  # patient's own samples.
  r <- repertoire[match(ref, repertoire$barcode), , drop = FALSE]
  check(
    paste(role, "CTaa in the repertoire file"),
    unique(r$CTaa),
    selected$CTaa[[index]]
  )
  check(
    paste(role, "repertoire samples"),
    sort(unique(r$sample)),
    sort(paste0(patient, " (", unique(pt$site), ")"))
  )
  # Every CD8 cell of the patient with this CTaa is in the reference set.
  same <- repertoire$barcode[
    repertoire$CTaa == selected$CTaa[[index]] &
      startsWith(repertoire$sample, paste0(patient, " ("))
  ]
  same_cd8 <- same[as.character(meta$lineage[match(same, cells)]) == "CD8"]
  check(
    paste(role, "CD8 cells of the clone in the repertoire file"),
    sort(same_cd8),
    sort(ref)
  )
  for (site in c("T", "N", "P", "L")) {
    check(
      sprintf("%s cells at %s", role, site),
      sum(meta$tissue_site[rows] == site),
      selected[[site]][[index]]
    )
  }
  clone[[role]] <- ref
}
# The Viewer's Clone Sharing page (unit tissue_site, grouped by patient)
# recomputed from the repertoire file: TRB clonotypes as V;J;CDR3 of the TRB
# chain, private = one site, within group = >= 2 sites of one patient, across
# groups = >= 2 patients.
pages_file <- file.path(data_dir, "viewer_pages.json")
if (file.exists(pages_file)) {
  rep_all <- do.call(
    rbind,
    lapply(names(immune), function(sample) {
      data.frame(
        barcode = immune[[sample]]$barcode,
        CTgene = immune[[sample]]$CTgene,
        CTaa = immune[[sample]]$CTaa,
        stringsAsFactors = FALSE
      )
    })
  )
  genes <- strsplit(rep_all$CTgene, "_", fixed = TRUE)
  aas <- strsplit(rep_all$CTaa, "_", fixed = TRUE)
  slot <- vapply(
    genes,
    function(g) {
      hit <- which(grepl("TRB", sub(";.*$", "", g), fixed = TRUE) & g != "NA")
      if (length(hit)) hit[[1]] else NA_integer_
    },
    1L
  )
  pick <- function(parts, i) {
    ifelse(
      is.na(i),
      NA_character_,
      mapply(
        function(p, k) if (is.na(k) || k > length(p)) NA_character_ else p[[k]],
        parts,
        i
      )
    )
  }
  seg <- pick(genes, slot)
  cdr3 <- pick(aas, slot)
  token <- function(prefix) {
    vapply(
      strsplit(ifelse(is.na(seg), "", seg), ".", fixed = TRUE),
      function(t) {
        hit <- t[grepl(paste0("^TRB", prefix), t)]
        if (length(hit)) hit[[1]] else NA_character_
      },
      ""
    )
  }
  vj <- data.frame(
    v = token("V"),
    j = token("J"),
    cdr3 = cdr3,
    barcode = rep_all$barcode,
    stringsAsFactors = FALSE
  )
  vj <- vj[!is.na(vj$v) & !is.na(vj$j) & !is.na(vj$cdr3) & nzchar(vj$cdr3), ]
  vj$clone <- paste(vj$v, vj$j, vj$cdr3, sep = ";")
  rows <- match(vj$barcode, cells)
  vj$site <- as.character(meta$tissue_site[rows])
  vj$patient <- as.character(meta$patient[rows])
  n_sites <- tapply(vj$site, vj$clone, function(x) length(unique(x)))
  n_patients <- tapply(vj$patient, vj$clone, function(x) length(unique(x)))
  class <- ifelse(
    n_sites <= 1,
    "Private",
    ifelse(n_patients >= 2, "Shared across groups", "Shared within group")
  )
  expected <- as.integer(table(factor(
    class,
    levels = c("Private", "Shared within group", "Shared across groups")
  )))
  shown <- jsonlite::read_json(pages_file)$clone_sharing
  observed <- as.integer(sub(
    " .*",
    "",
    strsplit(shown, "\n", fixed = TRUE)[[1]][1:3]
  ))
  check(
    "Clone Sharing (TRB; unit tissue_site; group patient): private / within / across",
    observed,
    expected
  )
}

checks <- do.call(rbind, checks)
utils::write.csv(
  checks,
  file.path(data_dir, "crb_checks.csv"),
  row.names = FALSE
)
if (!all(checks$ok)) {
  stop(
    "The CRB disagrees with the selection; see crb_checks.csv.",
    call. = FALSE
  )
}

d <- data.frame(
  barcode = cells,
  # match(), not [cells, ]: data frame row names match partially.
  x = umap[match(cells, rownames(umap)), 1L],
  y = umap[match(cells, rownames(umap)), 2L],
  meta_cluster = as.character(meta$meta_cluster),
  lineage = as.character(meta$lineage),
  site = as.character(meta$tissue_site),
  patient = as.character(meta$patient),
  pseudotime = trajectory$pseudotime[match(cells, rownames(trajectory))],
  stringsAsFactors = FALSE
)
stopifnot(
  sum(!is.na(d$pseudotime)) == nrow(trajectory),
  all(d$lineage[!is.na(d$pseudotime)] == "CD8")
)
d$role <- NA_character_
for (role in names(clone)) {
  d$role[match(clone[[role]], cells)] <- role
}
saveRDS(
  list(cells = d, patient = patient, selected = selected),
  file.path(inputs, "tcell.rds")
)
message(
  "All ",
  nrow(checks),
  " checks passed; wrote ",
  file.path(inputs, "tcell.rds")
)
