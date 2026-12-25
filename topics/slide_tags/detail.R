# Use the actual Viewer paths. The selected rows in the rank stack are in
# canonical order. Check that order against both independent source embeddings.
print_detail <- function() {
  geom <- jsonlite::read_json("geometry.json", simplifyVector=TRUE)
  p <- geom$links
  hit <- which(apply(p, 1, function(x) max(abs(x-geom$hover))) < 1e-4)
  stopifnot(identical(dim(p),c(83L,16L)), length(hit)==1, length(geom$hover)==16)
  project <- function(raw, screen) {
    fit <- lm(screen ~ raw[sel])
    stopifnot(max(abs(resid(fit))) < 0.001)
    unname(coef(fit)[1] + raw * coef(fit)[2])
  }
  ux <- project(u[,1],p[,1])
  uy <- project(u[,2],p[,2])
  sx <- project(xy[,1],p[,7])
  sy <- project(xy[,2],p[,8])
  k <- .155
  X <- function(x) 1+k*x
  Y <- function(y) 208-k*(y-55)
  amber <- "#C54C00"
  slate <- "#536577"
  pale <- "#DDE3E8"
  blue <- "#087F80"
  txt(1,222,"a",TAG_PT,2)
  txt(5,222,"Tracking 83 CD8 nuclei with the same TCRβ sequence",8,2)
  txt(169,222,"CASRASNEQFF",8,2,blue,"right")
  line(1,218.5,169,218.5,"#CBD4DB")
  txt(c(1,68,135),214.5,c("Expression","Tissue","TCRβ repertoire"),7.5,2)
  txt(c(1,68,135),210.5,c("UMAP","Spatial coordinates","Top sequence"),7,col=slate)

  # One common scale and crop for all three views.
  context <- function(x,y) {
    keep <- X(x)>1.3 & Y(y)>146.3 & Y(y)<207.7
    dot(X(x[keep]),Y(y[keep]),.28,pale)
  }
  context(ux,uy)
  context(sx,sy)
  trace <- function(rows, colour, weight) {
    xx <- as.vector(t(p[rows,seq(1,16,2),drop=FALSE]))
    yy <- as.vector(t(p[rows,seq(2,16,2),drop=FALSE]))
    grid.bezier(U(X(xx)),U(Y(yy)),id.lengths=rep(4,length(xx)/4),
                gp=gpar(col=colour,lwd=weight,lineend="round"))
  }
  trace(setdiff(seq_len(nrow(p)),hit),"#DB7C354A",.52)
  for (j in c(1,7,15)) dot(X(p[,j]),Y(p[,j+1]),.46,blue,"white")
  trace(hit,"white",3)
  trace(hit,amber,1.65)
  hx <- X(p[hit,c(1,7,15)])
  hy <- Y(p[hit,c(2,8,16)])
  ring <- function(x,y) {
    grid.circle(U(x),U(y),U(1.38),gp=gpar(fill="white",col=amber,lwd=1.5))
    dot(x,y,.62,blue)
  }
  ring(hx,hy)
  txt(145,hy[3],"Hovered nucleus",7,2,amber)
  line(143.1,hy[3],144.4,hy[3],amber)
  # Magnify the dense neighbourhood of the tracked UMAP point.
  z <- 5
  bx <- 35
  by <- 200.5
  w <- 14
  frame <- function(x,y,side,fill) grid.rect(U(x),U(y),U(side),U(side),
      gp=gpar(col=slate,fill=fill,lwd=.8))
  frame(hx[1],hy[1],w/z,NA)
  line(hx[1]+w/z/2,hy[1]+w/z/2,bx-w/2,by-w/2,slate)
  frame(bx,by,w,"white")
  xx <- (X(ux)-hx[1])*z
  yy <- (Y(uy)-hy[1])*z
  inside <- abs(xx)<w/2-.65 & abs(yy)<w/2-.65
  dot(bx+xx[inside],by+yy[inside],.44,pale)
  ii <- sel[inside[sel]]
  dot(bx+xx[ii],by+yy[ii],.64,blue,"white")
  ring(bx,by)
  txt(bx-w/2-2,by,"UMAP detail (5×)",7,2,slate,"right")
  line(1,144.5,169,144.5,"#CBD4DB")
  dot(2,140.5,.65,blue)
  txt(4,140.5,"Selected nuclei",7)
  line(36,140.5,43,140.5,"#EAB58D",1.3)
  txt(45,140.5,"Same nucleus across views",7)
  line(91,140.5,98,140.5,amber,1.65)
  ring(94.5,140.5)
  txt(100,140.5,"Hover highlight",7)
  txt(169,140.5,"72 of 83 in Tumour 2",7,2,ink,"right")
}
