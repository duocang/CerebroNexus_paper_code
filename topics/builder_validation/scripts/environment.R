## Record the software environment to <BV_RESULTS_DIR>/environment.txt
source(file.path(
  dirname(sub(
    "^--file=",
    "",
    grep("^--file=", commandArgs(FALSE), value = TRUE)
  )),
  "common.R"
))
out <- file.path(
  bv_results_dir,
  Sys.getenv("BV_ENV_OUT", "environment.txt")
)
rt <- bv_load_runtime()
sink(out)
cat("Date:", format(Sys.time(), tz = "UTC", usetz = TRUE), "\n")
cat("CerebroNexus ref:", Sys.getenv("CNX_REF", bv_commit), "\n")
cat("CerebroNexus installed: commit", bv_commit, "version", bv_version, "\n")
cat("CerebroNexus library:", find.package("CerebroNexus"), "\n")
cat(
  "Builder runtime files sourced (from inst/builder/app.R):",
  length(attr(rt, "runtime_files")),
  "\n"
)
cat("  ", paste(attr(rt, "runtime_files"), collapse = " "), "\n")
cat(
  "Builder runtime files app.R names that the install lacks:",
  paste(attr(rt, "skipped"), collapse = " "),
  "\n"
)
cat("Rscript:", Sys.which("Rscript"), "\n")
cat(
  "Chrome (chromote):",
  tryCatch(chromote::chromote_info()$path, error = function(e) "not found"),
  "\n\n"
)
pk <- c(
  "Seurat",
  "SeuratObject",
  "SeuratData",
  "stxBrain.SeuratData",
  "SingleCellExperiment",
  "rhdf5",
  "HDF5Array",
  "qs2",
  "shiny",
  "shinytest2",
  "chromote",
  "callr",
  "processx",
  "png",
  "EBImage",
  "RBioFormats",
  "Matrix",
  "httr"
)
for (p in pk) {
  cat(sprintf(
    "%-22s %s\n",
    p,
    tryCatch(as.character(packageVersion(p)), error = function(e) {
      "not installed"
    })
  ))
}
cat("\n")
print(sessionInfo())
sink()
cat(readLines(out, 12), sep = "\n")
