# Install the R packages this repository needs into your own library, without
# Nix. Only missing packages are installed.
#   Rscript install.R figures                         redraw the figures
#   Rscript install.R benchmark [--ref <ref>]         also install packages for the benchmarks
#   add --check to install nothing and only report what is missing (exit status 1)
# When running `benchmark`, CerebroNexus' Imports are read from `--cerebro-repo` + `--ref`
# (or from $CEREBRONEXUS_SRC/DESCRIPTION when pointed at a local source tree).
args <- commandArgs(TRUE)
what <- "figures"
ref <- NULL
repo <- NULL
check <- FALSE
i <- 1L
while (i <= length(args)) {
  a <- args[[i]]
  if (a %in% c("figures", "benchmark")) {
    what <- a
    i <- i + 1L
  } else if (a == "--check") {
    check <- TRUE
    i <- i + 1L
  } else if (a == "--ref" && i < length(args)) {
    ref <- args[[i + 1L]]
    i <- i + 2L
  } else if (a == "--cerebro-repo" && i < length(args)) {
    repo <- args[[i + 1L]]
    i <- i + 2L
  } else {
    stop(
      "Usage: Rscript install.R [figures|benchmark] [--ref <ref>] [--cerebro-repo <dir>] [--check]",
      call. = FALSE
    )
  }
}

cran <- getOption("repos")[["CRAN"]]
if (is.null(cran) || cran == "@CRAN@") {
  cran <- "https://cloud.r-project.org"
}
options(repos = c(CRAN = cran))

missing_pkgs <- function(pkgs) {
  pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
}
install <- function(pkgs, installer) {
  todo <- missing_pkgs(unique(pkgs))
  if (!length(todo) || check) {
    return(invisible())
  }
  message("Installing: ", paste(todo, collapse = ", "))
  installer(todo)
}

figures <- c(
  "ggplot2",
  "patchwork",
  "ggrastr",
  "ggrepel",
  "ggbeeswarm",
  "cowplot",
  "ragg",
  "scales",
  "svglite",
  "systemfonts",
  "png"
)
install(figures, function(p) install.packages(p))

if (what == "benchmark") {
  src <- Sys.getenv("CEREBRONEXUS_SRC")
  if (nzchar(src)) {
    desc <- file.path(src, "DESCRIPTION")
    if (!file.exists(desc)) {
      stop("CerebroNexus DESCRIPTION not found at ", desc, call. = FALSE)
    }
    desc_text <- readLines(desc, warn = FALSE)
  } else {
    source("topics/_shared/revision.R")
    info <- resolve_cerebronexus(ref = ref, repo = repo, allow_dirty = TRUE)
    desc_text <- cnx_git(
      info$repo,
      c("show", paste0(info$sha, ":DESCRIPTION"))
    )$out
  }
  tmp_dcf <- tempfile(fileext = ".dcf")
  on.exit(unlink(tmp_dcf), add = TRUE)
  writeLines(desc_text, tmp_dcf)
  imports <- read.dcf(tmp_dcf, fields = "Imports")[1, 1]
  imports <- trimws(sub("\\(.*", "", strsplit(imports, ",")[[1]]))
  base <- rownames(installed.packages(priority = "base"))
  imports <- setdiff(imports[nzchar(imports)], base)
  harness <- c(
    "DelayedArray",
    "HDF5Array",
    "rhdf5",
    "Seurat",
    "SeuratObject",
    "callr",
    "chromote",
    "processx",
    "ps",
    "testthat",
    "withr"
  )
  install("BiocManager", function(p) install.packages(p))
  install(c(imports, harness), function(p) {
    BiocManager::install(p, update = FALSE, ask = FALSE)
  })
  # builder_validation: the Visium anterior1 section comes from SeuratData (GitHub only) and its data package
  # stxBrain.SeuratData (SeuratData's own repository); EBImage and RBioFormats read the images.
  validation <- c("EBImage", "RBioFormats", "qs2", "shinytest2")
  install(validation, function(p) {
    BiocManager::install(p, update = FALSE, ask = FALSE)
  })
  install("SeuratData", function(p) {
    install("remotes", function(q) install.packages(q))
    remotes::install_github(
      "satijalab/seurat-data@3e51f44303069b64f5dc4d68e6a3d4a343f55c39",
      upgrade = "never"
    )
  })
  install("stxBrain.SeuratData", function(p) {
    install.packages(p, repos = "http://seurat.nygenome.org", type = "source")
  })
  validation <- c(validation, "SeuratData", "stxBrain.SeuratData")
}

still <- missing_pkgs(c(
  figures,
  if (what == "benchmark") c(imports, harness, validation)
))
if (length(still)) {
  stop(
    if (check) "Missing: " else "Still missing: ",
    paste(still, collapse = ", "),
    if (check) " (run setup_env.sh)",
    call. = FALSE
  )
}
message("All ", what, " packages are installed.")
