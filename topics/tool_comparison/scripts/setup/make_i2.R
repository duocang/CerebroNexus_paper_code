# I2: scRepertoire example Seurat object + TCR (CTaa etc.) -> $CNX_TC_DATA/inputs/I2_seurat.rds and a plain-text export for the h5ad writer.
D <- Sys.getenv("CNX_TC_DATA") # the tool-comparison data folder, set by make_inputs.sh
stopifnot(nzchar(D))
suppressMessages({
  library(Seurat)
  library(scRepertoire)
  library(Matrix)
})
data("scRep_example")
data("contig_list")
seu <- scRep_example
smp <- c("P17B", "P17L", "P18B", "P18L", "P19B", "P19L", "P20B", "P20L")
cl <- combineTCR(
  contig_list,
  samples = smp,
  removeNA = FALSE,
  removeMulti = FALSE,
  filterMulti = FALSE
)
seu <- combineExpression(
  cl,
  seu,
  cloneCall = "strict",
  proportion = FALSE,
  cloneSize = c(
    Single = 1,
    Small = 5,
    Medium = 20,
    Large = 100,
    Hyperexpanded = 500
  )
)
seu$sample <- seu$orig.ident
saveRDS(seu, file.path(D, "inputs/I2_seurat.rds"))
dir.create(
  file.path(D, "inputs/I2_export"),
  recursive = TRUE,
  showWarnings = FALSE
)
m <- GetAssayData(seu, assay = "RNA", layer = "counts")
Matrix::writeMM(m, file.path(D, "inputs/I2_export/counts.mtx"))
writeLines(rownames(m), file.path(D, "inputs/I2_export/genes.txt"))
writeLines(colnames(m), file.path(D, "inputs/I2_export/cells.txt"))
write.csv(
  seu@meta.data,
  file.path(D, "inputs/I2_export/meta.csv"),
  row.names = TRUE
)
write.csv(
  Embeddings(seu, "umap"),
  file.path(D, "inputs/I2_export/umap.csv"),
  row.names = TRUE
)
cat(
  "cells",
  ncol(seu),
  "genes",
  nrow(seu),
  "with CTaa",
  sum(!is.na(seu$CTaa)),
  "\n"
)
tt <- sort(table(seu$CTaa), decreasing = TRUE)
cat("top CTaa:", names(tt)[1], tt[[1]], "\n")
cat("VariableFeatures:", length(VariableFeatures(seu)), "\n")
