library(grid)
args <- commandArgs(TRUE)
script <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(), value=TRUE)[1]))
reference <- jsonlite::read_json(file.path(dirname(script), "inputs/linked-tracing.json"))
ids <- unlist(reference$selection$cells)
stopifnot(length(args)==2)
here <- dirname(script)
source(file.path(here, "../_shared/figure.R"))
source(file.path(here, "../manuscript/scripts/panel_head.R"))
source(file.path(here,"source.R"))
source(file.path(here,"analyse.R"))
study <- read_study(file.path(args[1],"slide-tags-melanoma","source"))
session <- normalizePath(args[2],mustWork=TRUE)
setwd(session)
cells <- study$cells
xy <- study$xy
u <- study$u
m <- study$m
a <- study$a
v <- study$v
actual <- jsonlite::read_json("GZMB.json",simplifyVector=TRUE)
snapshot <- function(file) unlist(jsonlite::read_json(file)$selection$cells)
joint <- m$selected & study$markers[,"GZMB"]>0 & study$markers[,"TOX"]==0
stopifnot(actual$gene=="GZMB",identical(as.numeric(actual$v),as.numeric(v$v)), actual$max==v$max,
          identical(sort(snapshot("selected.json")),sort(ids)),
          sum(joint)==40,identical(sort(snapshot("subset.json")),sort(cells[joint])))
stats <- analyse(study)
stopifnot(all(is.finite(stats$target_pct)),all(is.finite(stats$other_pct)))
write.table(stats,"expression_summary.tsv",sep="\t",quote=FALSE,row.names=FALSE)
cd <- match(a$barcode, cells)
sel <- which(m$selected)
g <- sort(table(m$group[nzchar(m$group)]), decreasing = T)
stopifnot(
  identical(cells, m$cell_barcode),
  length(sel) == 83,
  length(ids)==83L, !anyDuplicated(ids), setequal(ids,cells[sel]),
  length(g) == 410,
  !anyNA(cd),
  setequal(cd[a$beta %in% 'CASRASNEQFF'], sel),
  v$gene == 'GZMB',
  length(v$v) == length(cells)
)
# Recompute the published comparison using nuclei with reported TRB only.
eligible <- !is.na(a$beta) & nzchar(a$beta)
tab <- table(
  factor(a$lobe[eligible], levels = c("Tumour 2", "Tumour 1")),
  factor(a$beta[eligible] == "CASRASNEQFF", levels = c(TRUE, FALSE))
)
test <- fisher.test(tab)
stopifnot(
  nrow(a) == 1020,
  all(rowSums(tab) == c(403, 358)),
  all(tab[, 1] == c(72, 11)),
  round(test$estimate, 2) == 6.85,
  signif(test$p.value, 3) == 1.14e-11,
  length(unique(cells)) == 2535,
  sum(g) == 761,
  names(g)[1] == "CASRASNEQFF"
)
write.table(data.frame(contrast="Tumour 2 vs Tumour 1",
  tumour2_target=tab[1,1], tumour2_other=tab[1,2],
  tumour1_target=tab[2,1], tumour1_other=tab[2,2],
  odds_ratio=unname(test$estimate), lower=test$conf.int[1], upper=test$conf.int[2],
  fisher_two_sided=test$p.value), "enrichment.tsv", sep="\t", quote=FALSE, row.names=FALSE)
ink <- '#18232E'
soft <- '#495966'
purple <- '#903B87'
teal <- '#087D78'
rust <- '#CE692A'
grey <- '#D2D9DF'
pal <- hcl.colors(256, 'viridis')
C <- pal[v$v[sel] + 1]
U <- function(x) unit(x, 'mm')
txt <- function(x, y, s, z = 7, b = 1, col = ink, j = 'left', rot = 0) {
  grid.text(
    s,
    U(x),
    U(y),
    just = j,
    rot = rot,
    gp = gpar(fontfamily = FONT, fontsize = z, fontface = b, col = col)
  )
}
line <- function(x, y, X, Y, col = ink, w = .7) {
  grid.segments(U(x), U(y), U(X), U(Y), gp = gpar(col = col, lwd = w))
}
dot <- function(x, y, r, col, border = NA) {
  grid.circle(U(x), U(y), U(r), gp = gpar(fill = col, col = border, lwd = .36))
}
panel <- function(i, t) {
  pushViewport(viewport(
    x = U(1 + (i - 1) %% 3 * 57),
    y = U(if (i < 4) 67 else 0),
    width = U(54),
    height = U(69),
    just = c('left', 'bottom')
  ))
  txt(0, 66, letters[i+1], TAG_PT, 2)
  txt(PANEL_TITLE_INDENT_MM, 66, t, TEXT_PT, 2)
}
coord <- function(x) {
  k <- min(49 / apply(x, 2, function(z) diff(range(z))))
  sweep(
    sweep(x, 2, apply(x, 2, function(z) mean(range(z)))) * k,
    2,
    c(27, 34),
    '+'
  )
}
S <- coord(xy[cd, ])
A <- coord(xy)
V <- coord(u)
draw <- function() {
  grid.newpage()
  print_detail()
  panel(1, expression(bold(CD8)^"+" ~ bold("T cells by compartment")))
  dot(S[, 1], S[, 2], .40, ifelse(a$lobe == 'Tumour 1', rust, teal))
  dot(c(6, 30), 4, .72, c(rust, teal))
  txt(8, 4, 'Tumour 1')
  txt(32, 4, 'Tumour 2')
  popViewport()
  panel(2, 'TCRβ sequence in tissue')
  dot(S[, 1], S[, 2], .36, grey)
  s <- S[cd %in% sel, ]
  dot(s[, 1], s[, 2], .65, purple, 'white')
  dot(5, 4, .72, purple)
  txt(7, 4, 'CASRASNEQFF (83 nuclei)')
  popViewport()
  panel(3, 'Frequency among TCRβ calls')
  x <- c(21, 42)
  f <- rev(tab[,1]/rowSums(tab))*100
  y <- function(v) 13 + v * 1.76
  for (i in seq(0, 20, 5)) {
    line(11, y(i), 52, y(i), '#DCE3E9')
    txt(9, y(i), i, 6.6, j = 'right')
  }
  txt(2, 31, 'Target sequence (%)', 6.6, j = 'centre', rot = 90)
  grid.rect(
    U(x),
    U(13),
    U(12),
    U(f * 1.76),
    just = c('centre', 'bottom'),
    gp = gpar(col = NA, fill = c(rust, teal))
  )
  line(11, 13, 52, 13)
  txt(x, 9, c('Tumour 1', 'Tumour 2'), 6.7, j = 'centre')
  txt(x, 5, c('11/358', '72/403'), 6.6, col = soft, j = 'centre')
  txt(x, y(f) + 2.5, sprintf('%.1f%%', f), 7, 2, j = 'centre')
  txt(31, 59, sprintf('Odds ratio = %.2f',test$estimate), 7, j = 'centre')
  txt(
    31,
    54,
    expression(
      italic(P) ==
        1.14 %*%
          10^{
            -11
          }
    ),
    7,
    j = 'centre'
  )
  popViewport()
  for (i in 5:6) {
    panel(
      i-1,
      if (i == 5) 'GZMB expression on UMAP' else 'GZMB expression in tissue'
    )
    p <- if (i == 5) V else A
    dot(p[, 1], p[, 2], .28, '#DFE4E8')
    dot(p[sel, 1], p[sel, 2], .63, C, ink)
    grid.raster(
      as.raster(matrix(pal, 1)),
      x = U(27),
      y = U(4),
      width = U(26),
      height = U(1.7)
    )
    txt(12, 4, '0', 6.5, j = 'right')
    txt(42, 4, sprintf('%.2f',v$max), 6.5)
    popViewport()
  }
  panel(6, expression(bold("Marker detection in CD8")^"+" ~ bold("nuclei")))
  for (j in 1:2) {
    d <- stats[stats$region==paste("Tumour",j) & stats$gene!="joint",]
    x <- function(p) 14+(j-1)*21 + p*.166
    txt(x(50),59,paste("Tumour",j),6.6,2,j="centre")
    txt(x(50),55,sprintf("%d vs %d",d$n_target[1],d$n_other[1]),6.4,col=soft,j="centre")
    for (tick in c(0,50,100)) {
      line(x(tick),14,x(tick),52,"#DEE4E8")
      txt(x(tick),11,tick,6.1,j="centre")
    }
    y <- seq(49,16,length.out=nrow(d))
    if (j==1) txt(0,y,d$gene,6.6)
    line(x(d$target_pct),y,x(d$other_pct),y,"#98A5B0",1.3)
    dot(x(d$other_pct),y,.89,"white",ink)
    dot(x(d$target_pct),y,.74,purple)
  }
  txt(33,7,"Nuclei with transcript (%)",6.4,j="centre")
  dot(c(2,31),2.6,.81,c(purple,"white"),c(purple,ink))
  txt(c(4,33),2.6,c("CASRASNEQFF","Other TCRβ"),6.4)
  popViewport()
}
stopifnot(MAX_HEIGHT>=225)
source(file.path(here,"detail.R"))
ragg::agg_png("Slide-tags.png",width=WIDTH,height=225,units="mm",res=300)
draw()
dev.off()
cairo_pdf("Slide-tags.pdf",width=WIDTH/25.4,height=225/25.4)
draw()
dev.off()
