# Does the Viewer's drawing API run on a hardware GPU in Chrome, started the way viewer_performance starts it
# (chromote, gpu.R)? Tries headless and with a window, with WebGPU on and off (cnx_pick_chrome). Exit 0 and print the
# way and the renderer when one works; exit 1 when Chrome draws in software or has no WebGL either way.
#
#   Rscript topics/_shared/gpu_check.R
here <- dirname(normalizePath(
  sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[[1L]]),
  winslash = "/"
))
source(file.path(here, "gpu.R"))
options(chromote.timeout = 60)
p <- cnx_pick_chrome(function(mode, webgpu) {
  cnx_gpu_probe(cnx_chrome_gpu_args(webgpu), mode)
})
if (is.na(p$mode)) {
  message(cnx_no_gpu_message(p$renderer))
  quit(save = "no", status = 1L)
}
cat(sprintf(
  "Chrome (%s, %s) draws on %s\n",
  if (p$mode == "headless") "headless" else "with a window",
  p$api,
  p$renderer
))
