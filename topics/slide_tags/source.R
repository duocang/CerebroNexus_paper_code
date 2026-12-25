.st_beta <- "CASRASNEQFF"

.st_sources <- function() {
  scp <- "https://singlecell.broadinstitute.org/single_cell/api/v1/studies/SCP2176/clusters/HumanMelanomaMultiome_"
  list(
    rna = list(
      file = "HumanMelanoma_RNA.h5ad",
      size = 64131071,
      url = paste0(
        "https://raw.githubusercontent.com/cuhklinlab/MultiGATE/",
        "7e846af5c5f5cf6a8f318dd432b68fc0752030d3/docs/source/data_tutorial/slide_tags/HumanMelanoma_RNA.h5ad"
      ),
      sha256 = "022e029f94920181703d2bf5ab4101352a776a1ef5f2ddf874dbb6b3007fce69"
    ),
    tcr = list(
      file = "41586_2023_6837_MOESM12_ESM.csv",
      size = 59020,
      url = "https://pmc-oa-opendata.s3.amazonaws.com/PMC10764288.1/41586_2023_6837_MOESM12_ESM.csv",
      sha256 = "5925974c62f747ae03a7b2e3b7836a7f75f1e8a47cec5217ed94b5e2b874fad5"
    ),
    cluster = list(
      file = "cluster.json",
      url = paste0(scp, "cluster.csv"),
      sha256 = "68b4e44c29f1dab21b67c30c676b6e117b0498c71bd0781319d32ba70ccd021d"
    ),
    spatial = list(
      file = "spatial.json",
      url = paste0(scp, "spatial.csv"),
      sha256 = "3148f8d4eedcab39f7baac44710f43582472fe80deb351f5e7393fb06c493c1f"
    )
  )
}

.st_order <- function(expected, actual) {
  if (
    anyNA(expected) ||
      anyDuplicated(expected) ||
      anyNA(actual) ||
      anyDuplicated(actual) ||
      !setequal(expected, actual)
  ) {
    stop("Slide-tags barcode mismatch or duplicate.")
  }
  match(expected, actual)
}

.st_view <- function(path, cells) {
  x <- jsonlite::read_json(path, simplifyVector = TRUE)
  stopifnot(identical(x$subsample, "all"), x$numPoints == length(cells))
  z <- as.data.frame(x$data)
  z[.st_order(cells, z$cells), ]
}


# Independent reconstruction from the public study. Keep study files outside Git.
read_study <- function(folder) {
  # run-demo.R owns downloads. Verify the pinned sources independently.
  files <- vapply(.st_sources(), function(x) {
    dest <- file.path(folder, x$file)
    if (!file.exists(dest) || digest::digest(file=dest, algo="sha256") != x$sha256)
      stop("Missing or unexpected study file: ",dest)
    dest
  }, character(1))
  read <- function(key) as.vector(rhdf5::h5read(files[["rna"]], key))
  cells <- read("obs/_index")
  genes <- make.unique(read("var/_index"), sep = "-")
  stopifnot(!anyDuplicated(cells), !anyDuplicated(genes))
  stopifnot(length(cells) == 2535L, length(genes) == 14807L, "GZMB" %in% genes)
  um <- .st_view(files[["cluster"]], cells)
  xy <- .st_view(files[["spatial"]], cells)
  spatial <- t(rhdf5::h5read(files[["rna"]], "obsm/spatial"))
  stopifnot(
    identical(um$annotations, xy$annotations),
    max(abs(spatial - cbind(xy$x, xy$y))) <= 0.000501
  )
  # Rotate the original coordinates by 180 degrees to match Fig. 4e.
  spatial <- -spatial
  cd8 <- xy$annotations == "T_CD8"
  tcr <- read.csv(files[["tcr"]], stringsAsFactors = FALSE)
  names(tcr)[1] <- "barcode"
  tcr <- tcr[.st_order(cells[cd8], tcr$barcode), ]
  tcr$lobe <- sub("^T_CD8_lobe_", "Tumour ", tcr$cell_type_2_lobe)
  stopifnot(nrow(tcr) == 1020L, all(tcr$lobe %in% c("Tumour 1", "Tumour 2")))

  # X already contains the values exposed by this H5AD route.
  stopifnot(
    rhdf5::h5readAttributes(files[["rna"]], "X")[["encoding-type"]] ==
      "csr_matrix"
  )
  targets <- c("GZMB", "PRF1", "NKG7", "IFNG", "TOX", "PDCD1", "TCF7")
  indices <- read("X/indices")
  ptr <- read("X/indptr")
  values <- read("X/data")
  markers <- sapply(targets, function(gene) {
    if (!gene %in% genes) return(rep(NA_real_, length(cells)))
    ix <- which(indices == match(gene, genes) - 1L)
    row <- findInterval(ix - 1L, ptr)
    stopifnot(!anyDuplicated(row))
    value <- numeric(length(cells))
    value[row] <- values[ix]
    value
  })
  value <- markers[, "GZMB"]
  stopifnot(all(is.finite(value)), max(value) > 0)
  group <- tcr$beta[match(cells, tcr$barcode)]
  list(
    markers = markers, depth = read("obs/total_counts"),
    cells = cells,
    xy = spatial,
    u = cbind(um$x, um$y),
    a = tcr,
    m = data.frame(
      cell_barcode = cells,
      group = ifelse(is.na(group), "", group),
      selected = group %in% .st_beta
    ),
    v = list(
      gene = "GZMB",
      v = as.integer(round(value / max(value) * 255)),
      max = round(max(value), 3)
    )
  )
}
