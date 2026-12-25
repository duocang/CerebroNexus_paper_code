# One specimen. Report within-compartment detection, with a depth sensitivity check.
analyse <- function(study) {
  a <- study$a
  idx <- match(a$barcode, study$cells)
  marker <- study$markers[idx, , drop = FALSE]
  depth <- study$depth[idx]
  called <- !is.na(a$beta) & nzchar(a$beta)
  target <- a$beta %in% "CASRASNEQFF"
  stopifnot(!anyDuplicated(idx), all(depth > 0), sum(target)==83, sum(called)==761)
  # Sensitivity analysis only. Reuse controls across target nuclei, averaging
  # within each matched set first so every target has the same weight.
  xy <- study$xy[idx,,drop=FALSE]
  candidates <- lapply(which(target), function(i) {
    pool <- which(called & !target & a$lobe==a$lobe[i] &
                  abs(log(depth/depth[i])) <= log(1.25))
    stopifnot(length(pool)>0)
    distance2 <- rowSums(sweep(xy[pool,,drop=FALSE],2,xy[i,])^2)
    head(pool[order(distance2, a$barcode[pool])],5)
  })
  marker <- cbind(marker, joint=as.integer(marker[,"GZMB"]>0 & marker[,"TOX"]==0))
  do.call(rbind, lapply(colnames(marker), function(gene) {
    do.call(rbind, lapply(c("Tumour 1","Tumour 2"), function(region) {
      keep <- called & a$lobe == region
      z <- target[keep]
      y <- marker[keep, gene]
      d <- log(depth[keep])
      # Linear probability model. The coefficient is a descriptive adjusted difference.
      adjusted <- if (all(is.finite(y))) coef(lm(I(y > 0) ~ z + d))[2] else NA_real_
      matches <- candidates[a$lobe[target]==region]
      matched <- vapply(matches, function(ix) mean(marker[ix,gene]>0), numeric(1))
      data.frame(gene, region, n_target=sum(z), n_other=sum(!z),
        detected_target=sum(y[z]>0), detected_other=sum(y[!z]>0),
        target_pct=100*mean(y[z]>0), other_pct=100*mean(y[!z]>0),
        delta_pp=100*(mean(y[z]>0)-mean(y[!z]>0)), adjusted_pp=100*unname(adjusted),
        depth_target=median(depth[keep][z]), depth_other=median(depth[keep][!z]),
        matched_pp=100*(mean(y[z]>0)-mean(matched)), matched_unique=length(unique(unlist(matches))),
        min_controls=min(lengths(matches)))
    }))
  }))
}
