# Installs the comparison R library into env/rlib (run with env set by run_r.sh / harness).
# Usage: Rscript --vanilla scripts/setup/setup_r.R [--check]   (--check: install nothing, report what is missing)
check <- "--check" %in% commandArgs(TRUE)
lib <- normalizePath("env/rlib", winslash = "/", mustWork = TRUE)
.libPaths(lib)
cat("libPaths:", .libPaths(), "\n")
options(
  repos = c(CRAN = "https://cloud.r-project.org"),
  Ncpus = 8L,
  install.packages.compile.from.source = "never"
)
if (!check && !requireNamespace("BiocManager", quietly = TRUE)) {
  install.packages("BiocManager", lib = lib)
}
if (!check && !requireNamespace("remotes", quietly = TRUE)) {
  install.packages("remotes", lib = lib)
}
if (!check) {
  cat("Bioc version:", as.character(BiocManager::version()), "\n")
}
cran_bioc <- c(
  "iSEE",
  "anndataR",
  "SingleCellExperiment",
  "HDF5Array",
  "rhdf5",
  "hdf5r",
  "Seurat",
  "scRepertoire",
  "shiny",
  "shinyhelper",
  "DT",
  "ggrepel",
  "ggdendro",
  "gridExtra",
  "data.table",
  "jsonlite",
  "RColorBrewer",
  "glue",
  "readr",
  "R.utils",
  "reticulate",
  "Matrix",
  "ggplot2",
  "arrow",
  "qs2",
  "digest"
)
if (check) {
  need <- c(cran_bioc, "ShinyCell")
  gone <- need[
    !vapply(need, requireNamespace, TRUE, lib.loc = lib, quietly = TRUE)
  ]
  if (length(gone)) {
    stop(
      "Missing in env/rlib: ",
      paste(gone, collapse = ", "),
      " (run setup_env.sh)",
      call. = FALSE
    )
  }
  cat("All comparison packages are in env/rlib\n")
  quit(save = "no", status = 0L)
}
missing <- cran_bioc[
  !vapply(cran_bioc, requireNamespace, TRUE, lib.loc = lib, quietly = TRUE)
]
if (length(missing)) {
  BiocManager::install(
    missing,
    lib = lib,
    ask = FALSE,
    update = FALSE,
    type = "binary"
  )
}
if (!requireNamespace("ShinyCell", lib.loc = lib, quietly = TRUE)) {
  cat("---- ShinyCell\n")
  remotes::install_github(
    "SGDDNB/ShinyCell@5c61db78cdd624636e161406d5d42aeb2c0f1205", # the commit of the comparison (ShinyCell 2.1.0)
    lib = lib,
    dependencies = TRUE,
    upgrade = "never",
    INSTALL_opts = "--no-multiarch"
  )
}
# CerebroNexus itself is NEVER installed into env/rlib: each run installs the requested --ref into
# the isolated <sha12> library and asserts its version + commit SHA at runtime.
cat("---- done\n")
