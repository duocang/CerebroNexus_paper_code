# Choose the tracked clones from the published tables, before the Viewer is
# opened, by rules fixed in advance (the constants below; README "Selection
# rules").
#
#   Rscript scripts/select_clones.R <raw-dir> <out-dir>
#
# <raw-dir> holds the members unpacked from the Zenodo archives:
#   metaInfo/panC.freq.all.meta.tb.rds, metaInfo/CD8_Tex.dpt_pseudotime.txt.gz,
#   tcr/byCell/tcr.zhangLab.comb.flt.rds.
# Clones, samples and the pseudotime are defined exactly as
# data-raw/large-demo/prepare_viewer_tcell_data.R of the locked CerebroNexus
# commit defines them for the Viewer (re-implemented here so that the choice
# does not go through the Viewer).

## ---- rules (fixed before the first run; do not tune on the result) ----------

LINEAGE <- "CD8" # only CD8 cells count
SITES_REQUIRED <- c("T", "N", "P") # a patient needs TCR-bearing CD8 cells at all three
K_BLOOD <- 5L # primary clone: at least this many cells in P
CONTROL_MIN_T <- 10L # control clone: at least this many cells in T ...
CONTROL_ZERO_SITES <- c("N", "P") # ... and no cell at these sites
# Primary clone: a clone with the patient's largest T count (ties included)
# that has >= K_BLOOD cells in P. Across patients: largest T count, then
# patient identifier (alphabetical, radix order), then CTaa (alphabetical).
# Control clone: same patient, largest T count, then CTaa (alphabetical).

## ---- definitions shared with the Viewer build -------------------------------

pick_chain <- function(first, second) {
  first <- as.character(first)
  second <- as.character(second)
  ifelse(is.na(first), second, first)
}

join_chains <- function(first, second) {
  first[is.na(first)] <- ""
  second[is.na(second)] <- ""
  out <- sub("^_", "", paste(first, second, sep = "_"))
  sub("_$", "", out)
}

# The TCR table names cells by cellID within dataset.old; a name that is not
# unique in the cell table maps to no cell.
tcr_cell_ids <- function(tcr, meta) {
  key <- paste(meta$cellID, meta$dataset.old, sep = "\r")
  ambiguous <- key %in% key[duplicated(key)]
  index <- match(paste(tcr$Cell_Name, tcr$dataset.old, sep = "\r"), key)
  index[!is.na(index) & ambiguous[index]] <- NA_integer_
  as.character(meta$cellID.uniq)[index]
}

# One row per TCR-bearing cell of the cell table: CTaa as the Viewer builds it
# (first alpha and first beta chain; the second only when the first is absent).
clone_table <- function(tcr, meta) {
  alpha_id <- pick_chain(tcr$Identifier.A1, tcr$Identifier.A2)
  beta_id <- pick_chain(tcr$Identifier.B1, tcr$Identifier.B2)
  nt <- join_chains(gsub("_", ":", alpha_id), gsub("_", ":", beta_id))
  aa <- join_chains(
    pick_chain(tcr$CDR3.A1, tcr$CDR3.A2),
    pick_chain(tcr$CDR3.B1, tcr$CDR3.B2)
  )
  barcode <- tcr_cell_ids(tcr, meta)
  keep <- nzchar(nt) & nzchar(aa) & !is.na(barcode)
  out <- data.frame(
    barcode = barcode[keep],
    CTaa = aa[keep],
    stringsAsFactors = FALSE
  )
  if (anyDuplicated(out$barcode)) {
    stop("A cell has two TCR records.", call. = FALSE)
  }
  row <- match(out$barcode, meta$cellID.uniq)
  out$patient <- as.character(meta$patient.uid)[row]
  out$site <- as.character(meta$loc)[row]
  out$lineage <- as.character(meta$stype)[row]
  out$meta_cluster <- as.character(meta$meta.cluster)[row]
  out
}

# Published CD8 diffusion pseudotime per cell (from its mini-cluster) and the
# Viewer's rank-scaled value over all cells on the continuum.
cell_pseudotime <- function(meta, pseudotime) {
  names(pseudotime)[1L] <- "mini_cluster"
  index <- match(
    paste(meta$stype, meta$miniCluster),
    paste("CD8", pseudotime$mini_cluster)
  )
  on_path <- !is.na(index) &
    meta$meta.cluster %in% unique(pseudotime$meta.cluster)
  dpt <- rep(NA_real_, nrow(meta))
  dpt[on_path] <- pseudotime$dpt_pseudotime[index[on_path]]
  scaled <- rep(NA_real_, nrow(meta))
  scaled[on_path] <- rank(dpt[on_path], ties.method = "average") / sum(on_path)
  data.frame(
    barcode = as.character(meta$cellID.uniq),
    cd8_dpt = dpt,
    pseudotime = scaled,
    stringsAsFactors = FALSE
  )
}

## ---- selection ----------------------------------------------------------------

# Cells per patient x clone x site (CD8 only), wide, with columns T N P L.
clone_counts <- function(clones, sites = c("T", "N", "P", "L")) {
  cd8 <- clones[clones$lineage == LINEAGE, , drop = FALSE]
  key <- paste(cd8$patient, cd8$CTaa, sep = "\r")
  tab <- table(factor(key), factor(cd8$site, levels = sites))
  parts <- do.call(rbind, strsplit(rownames(tab), "\r", fixed = TRUE))
  out <- data.frame(
    patient = parts[, 1L],
    CTaa = parts[, 2L],
    stringsAsFactors = FALSE
  )
  for (site in sites) {
    out[[site]] <- as.integer(tab[, site])
  }
  out[order(out$patient, out$CTaa, method = "radix"), , drop = FALSE]
}

eligible_patients <- function(counts) {
  per <- rowsum(as.matrix(counts[SITES_REQUIRED]), counts$patient)
  sort(
    rownames(per)[rowSums(per > 0) == length(SITES_REQUIRED)],
    method = "radix"
  )
}

# The primary clone, or a zero-row data frame when the rules choose none.
select_primary <- function(counts) {
  counts <- counts[
    counts$patient %in% eligible_patients(counts),
    ,
    drop = FALSE
  ]
  top_t <- stats::ave(counts$T, counts$patient, FUN = max)
  candidates <- counts[
    counts$T == top_t & counts$T > 0 & counts$P >= K_BLOOD,
    ,
    drop = FALSE
  ]
  candidates <- candidates[
    order(-candidates$T, candidates$patient, candidates$CTaa, method = "radix"),
    ,
    drop = FALSE
  ]
  candidates[seq_len(min(1L, nrow(candidates))), , drop = FALSE]
}

select_control <- function(counts, patient) {
  own <- counts[counts$patient == patient, , drop = FALSE]
  zero <- Reduce(
    `&`,
    lapply(CONTROL_ZERO_SITES, function(site) own[[site]] == 0L)
  )
  candidates <- own[own$T >= CONTROL_MIN_T & zero, , drop = FALSE]
  candidates <- candidates[
    order(-candidates$T, candidates$CTaa, method = "radix"),
    ,
    drop = FALSE
  ]
  candidates[seq_len(min(1L, nrow(candidates))), , drop = FALSE]
}

# Clones of one patient by the set of sites (T, N, P) they are seen at.
sharing_summary <- function(counts, patient, lineage) {
  own <- counts[counts$patient == patient, , drop = FALSE]
  seen <- own[, c("T", "N", "P")] > 0
  pattern <- apply(seen, 1L, function(x) {
    paste(c("T", "N", "P")[x], collapse = "+")
  })
  pattern <- pattern[nzchar(pattern)]
  sites <- lengths(strsplit(pattern, "+", fixed = TRUE))
  data.frame(
    patient = patient,
    lineage = lineage,
    sites = c(
      names(table(pattern)),
      "private (one site)",
      "shared (two or more sites)",
      "shared by T, N and P"
    ),
    clones = c(
      as.integer(table(pattern)),
      sum(sites == 1L),
      sum(sites >= 2L),
      sum(pattern == "T+N+P")
    ),
    stringsAsFactors = FALSE
  )
}

## ---- main ---------------------------------------------------------------------

main <- function(raw, out) {
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  meta <- as.data.frame(readRDS(file.path(
    raw,
    "metaInfo",
    "panC.freq.all.meta.tb.rds"
  )))
  tcr <- as.data.frame(readRDS(file.path(
    raw,
    "tcr",
    "byCell",
    "tcr.zhangLab.comb.flt.rds"
  )))
  pseudotime <- as.data.frame(data.table::fread(file.path(
    raw,
    "metaInfo",
    "CD8_Tex.dpt_pseudotime.txt.gz"
  )))
  message(sprintf(
    "Cells %s, TCR rows %s, TCR patients %d",
    format(nrow(meta), big.mark = ","),
    format(nrow(tcr), big.mark = ","),
    length(unique(tcr$patient))
  ))
  clones <- clone_table(tcr, meta)
  counts <- clone_counts(clones)
  message(sprintf(
    "Patients with CD8 TCR data at %s: %d",
    paste(SITES_REQUIRED, collapse = ", "),
    length(eligible_patients(counts))
  ))

  primary <- select_primary(counts)
  if (!nrow(primary)) {
    stop(
      "The rules choose no primary clone; stopping without relaxing them.",
      call. = FALSE
    )
  }
  patient <- primary$patient
  control <- select_control(counts, patient)
  if (!nrow(control)) {
    stop(
      "The rules choose no control clone in ",
      patient,
      "; stopping.",
      call. = FALSE
    )
  }

  chosen <- rbind(
    cbind(role = "primary", primary),
    cbind(role = "control", control)
  )
  # All-lineage cell counts of the same CTaa in the patient, for the record.
  same <- clones[
    clones$patient == patient & clones$CTaa %in% chosen$CTaa,
    ,
    drop = FALSE
  ]
  chosen$cells_cd8 <- chosen$T + chosen$N + chosen$P + chosen$L
  chosen$cells_all_lineages <- as.integer(table(factor(
    same$CTaa,
    levels = chosen$CTaa
  )))
  chosen$k_blood <- K_BLOOD
  chosen$control_min_t <- CONTROL_MIN_T
  utils::write.csv(
    chosen,
    file.path(out, "selected_clones.csv"),
    row.names = FALSE
  )

  pt <- cell_pseudotime(meta, pseudotime)
  for (index in seq_len(nrow(chosen))) {
    role <- chosen$role[[index]]
    cells <- clones[
      clones$patient == patient &
        clones$CTaa == chosen$CTaa[[index]] &
        clones$lineage == LINEAGE,
      ,
      drop = FALSE
    ]
    cells <- cells[order(cells$barcode, method = "radix"), , drop = FALSE]
    writeLines(
      cells$barcode,
      file.path(out, sprintf("reference_barcodes_%s.txt", role))
    )
    composition <- as.data.frame(
      table(site = cells$site, meta_cluster = cells$meta_cluster),
      stringsAsFactors = FALSE
    )
    composition <- composition[composition$Freq > 0, , drop = FALSE]
    names(composition)[3L] <- "cells"
    utils::write.csv(
      composition,
      file.path(out, sprintf("composition_%s.csv", role)),
      row.names = FALSE
    )
    rows <- match(cells$barcode, pt$barcode)
    utils::write.csv(
      data.frame(
        barcode = cells$barcode,
        site = cells$site,
        meta_cluster = cells$meta_cluster,
        cd8_dpt = pt$cd8_dpt[rows],
        pseudotime = pt$pseudotime[rows]
      ),
      file.path(out, sprintf("pseudotime_%s.csv", role)),
      row.names = FALSE
    )
  }

  all_counts <- local({
    key <- paste(clones$patient, clones$CTaa, sep = "\r")
    tab <- table(
      factor(key),
      factor(clones$site, levels = c("T", "N", "P", "L"))
    )
    parts <- do.call(rbind, strsplit(rownames(tab), "\r", fixed = TRUE))
    data.frame(
      patient = parts[, 1L],
      CTaa = parts[, 2L],
      T = tab[, "T"],
      N = tab[, "N"],
      P = tab[, "P"],
      L = tab[, "L"],
      stringsAsFactors = FALSE
    )
  })
  utils::write.csv(
    rbind(
      sharing_summary(counts, patient, "CD8"),
      sharing_summary(all_counts, patient, "all")
    ),
    file.path(out, "sharing_summary.csv"),
    row.names = FALSE
  )
  # Per-clone site counts of the patient (all lineages; the Viewer's Clone
  # Sharing counts every TCR-bearing cell of a sample).
  utils::write.csv(
    all_counts[all_counts$patient == patient, , drop = FALSE],
    file.path(out, "patient_clones.csv"),
    row.names = FALSE
  )
  print(chosen)
  invisible(chosen)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L) {
    stop("Usage: select_clones.R <raw-dir> <out-dir>", call. = FALSE)
  }
  main(args[[1L]], args[[2L]])
}
