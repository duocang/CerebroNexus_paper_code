# Writes the two CRBs of the `fixture` scenarios (scripts/scenarios.tsv) from the builder_performance fixture
# cells100k.rds (100 000 cells, 198 M non-zero values), each with its Viewer Pack beside it:
#   embedded_100k   the expression matrix inside the CRB: the case where createShinyApp()'s preflight used to read the
#                   CRB a second time to check the Viewer Pack
#   h5_100k         a thin CRB with an H5 sidecar, at a size between `example` and `1m`
# Usage: Rscript topics/app_export/scripts/fixtures.R --from ../data/builder-perf --out ../data/app-export
#   [--candidate REF] [--cerebro-repo DIR]
# The revision that writes them is the pin (or --candidate), installed the way run.R installs it: a CRB written by an
# older package is refused by a newer one ("retired format"), so the fixtures must come from the revision measured.
# Its version is recorded in VERSION; the MD5 of each CRB is in the run's manifest.
here <- normalizePath(
  dirname(sub(
    "^--file=",
    "",
    grep("^--file=", commandArgs(FALSE), value = TRUE)[[1L]]
  )),
  winslash = "/"
)
topic <- dirname(here)
shared <- file.path(dirname(topic), "_shared")
for (f in c("cli.R", "install.R")) {
  source(file.path(shared, "measure", f))
}
source(file.path(shared, "pin.R"))
opt <- parse_cli(commandArgs(TRUE))
if (is.null(opt$from) || is.null(opt$out)) {
  stop(
    "--from DIR (builder_performance fixtures) and --out DIR are required",
    call. = FALSE
  )
}
rds <- file.path(opt$from, "cells100k.rds")
if (!file.exists(rds)) {
  stop(
    "no cells100k.rds in ",
    opt$from,
    " (topics/builder_performance/scripts/fixtures.R writes it)",
    call. = FALSE
  )
}
repo <- normalizePath(
  if (is.null(opt$cerebro_repo)) {
    file.path(dirname(dirname(topic)), "..", "CerebroNexus")
  } else {
    opt$cerebro_repo
  },
  winslash = "/"
)
cache <- file.path(
  if (.Platform$OS.type == "windows") {
    Sys.getenv("LOCALAPPDATA")
  } else {
    file.path(Sys.getenv("HOME"), ".cache")
  },
  "cerebronexus-app-export"
)
rev <- install_revision(
  repo,
  if (is.null(opt$candidate)) read_pin()$commit else opt$candidate,
  cache
)
message("writing with CerebroNexus ", rev$version, " (", rev$s12, ")")
suppressPackageStartupMessages({
  library(CerebroNexus, lib.loc = rev$lib)
  library(Seurat)
})
seurat <- readRDS(rds)
for (mode in c("embedded", "h5")) {
  dir <- file.path(opt$out, paste0(mode, "_100k"))
  unlink(dir, recursive = TRUE)
  dir.create(dir, recursive = TRUE)
  file <- file.path(dir, sprintf("cerebro_%s_100k.crb", mode))
  message(mode, ": ", file)
  exportFromSeurat(
    seurat,
    assay = "RNA",
    slot = "data",
    file = file,
    experiment_name = paste0("app_export_", mode),
    organism = "mm",
    groups = c("sample", "cluster", "cell_type"),
    nUMI = "nCount_RNA",
    nGene = "nFeature_RNA",
    expression_matrix_mode = mode,
    h5_compression_level = 0L,
    codec = "qs2",
    viewer_binary = "always",
    verbose = FALSE
  )
  stopifnot(file.exists(file), dir.exists(sub("[.]crb$", ".viewer", file)))
}
writeLines(
  rev$version,
  file.path(opt$out, "VERSION")
)
message("done: ", opt$out)
