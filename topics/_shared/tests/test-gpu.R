# The rule that tells a hardware WebGL renderer from a software one (gpu.R; gpu_check.py uses the same pattern).
library(testthat)
shared <- if (file.exists(file.path(getwd(), "gpu.R"))) {
  getwd()
} else if (file.exists(file.path(getwd(), "..", "gpu.R"))) {
  normalizePath(file.path(getwd(), ".."))
} else {
  normalizePath(file.path(getwd(), "topics", "_shared"))
}
source(file.path(shared, "gpu.R"))

test_that("software and missing renderers are refused, hardware ones pass", {
  soft <- c(
    "ANGLE (Google, Vulkan 1.3.0 (SwiftShader Device (Subzero) (0x0000C0DE)), SwiftShader driver)",
    "ANGLE (Mesa, Vulkan 1.3.274 (llvmpipe (LLVM 17.0.6 256 bits) (0x00000000)), llvmpipe)",
    "ANGLE (Microsoft, Microsoft Basic Render Driver (0x0000008C) Direct3D11 vs_5_0 ps_5_0, D3D11)",
    "none",
    "unknown",
    "",
    NA_character_
  )
  hard <- c(
    "ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11)",
    "ANGLE (Microsoft Corporation, D3D12 (Intel(R) UHD Graphics 770), OpenGL 4.1)",
    "ANGLE (Intel, Mesa Intel(R) UHD Graphics 770 (ADL-S GT1), OpenGL 4.6)"
  )
  for (r in soft) {
    expect_true(cnx_software_renderer(r), info = r)
  }
  for (r in hard) {
    expect_false(cnx_software_renderer(r), info = r)
  }
  expect_true(cnx_software_renderer(character()))
})

test_that("the Chrome arguments turn the GPU on, WebGPU as asked, and take PERF_CHROME_ARGS", {
  withr::local_envvar(PERF_CHROME_ARGS = "--use-adapter-luid=0,1 --foo")
  a <- cnx_chrome_gpu_args(webgpu = TRUE)
  expect_false("--disable-gpu" %in% a)
  expect_true(all(
    c(
      "--ignore-gpu-blocklist",
      "--enable-unsafe-webgpu",
      "--use-adapter-luid=0,1",
      "--foo"
    ) %in%
      a
  ))
  expect_false(
    "--enable-unsafe-webgpu" %in% cnx_chrome_gpu_args(webgpu = FALSE)
  )
  withr::local_envvar(CNX_CHROME_WEBGPU = "off")
  expect_false("--enable-unsafe-webgpu" %in% cnx_chrome_gpu_args())
})

test_that("the API that counts is WebGPU when there is an adapter, else WebGL", {
  e <- cnx_gpu_effective(list(
    webgl = "D3D12 (RTX 4060)",
    webgpu = "nvidia lovelace"
  ))
  expect_identical(e$api, "WebGPU")
  e <- cnx_gpu_effective(list(webgl = "D3D12 (RTX 4060)", webgpu = "none"))
  expect_identical(e, list(api = "WebGL", renderer = "D3D12 (RTX 4060)"))
  expect_true(cnx_software_renderer("google swiftshader (fallback adapter)"))
})

test_that("headless with WebGPU first; WebGPU off when its adapter is software; a window when only a window works", {
  win <- list(
    webgl = "ANGLE (NVIDIA, RTX 4060 Direct3D11)",
    webgpu = "nvidia lovelace"
  )
  wsl_on <- list(
    webgl = "ANGLE (Microsoft Corporation, D3D12 (NVIDIA GeForce RTX 4060), OpenGL 4.6)",
    webgpu = "google swiftshader (fallback adapter)"
  )
  wsl_off <- list(webgl = wsl_on$webgl, webgpu = "none")
  headless_none <- list(
    webgl = "none",
    webgpu = "google swiftshader (fallback adapter)"
  )
  probe <- function(table) {
    function(mode, webgpu) table[[paste(mode, webgpu)]]
  }
  # Windows: the first try works
  p <- cnx_pick_chrome(probe(list("headless TRUE" = win)), display = TRUE)
  expect_identical(
    p[c("mode", "webgpu", "api")],
    list(mode = "headless", webgpu = TRUE, api = "WebGPU")
  )
  # WSL: only a window reaches the GPU, and only through WebGL
  t <- list(
    "headless TRUE" = headless_none,
    "headless FALSE" = list(webgl = "none", webgpu = "none"),
    "headed TRUE" = wsl_on,
    "headed FALSE" = wsl_off
  )
  p <- cnx_pick_chrome(probe(t), display = TRUE)
  expect_identical(
    p[c("mode", "webgpu", "api")],
    list(mode = "headed", webgpu = FALSE, api = "WebGL")
  )
  expect_match(p$renderer, "D3D12")
  # no display: nothing works, and the message says what was tried
  p <- cnx_pick_chrome(probe(t), display = FALSE)
  expect_true(is.na(p$mode))
  expect_match(p$renderer, "headless, WebGPU on: WebGPU google swiftshader")
  expect_match(p$renderer, "with a window: no display")
})

test_that("CNX_CHROME_MODE and CNX_CHROME_WEBGPU fix the setup and are checked", {
  withr::local_envvar(CNX_CHROME_MODE = "headed", CNX_CHROME_WEBGPU = "off")
  expect_identical(cnx_chrome_setup(), list(mode = "headed", webgpu = FALSE))
  expect_identical(cnx_chrome_mode(), "headed")
  withr::local_envvar(CNX_CHROME_MODE = "windowed")
  expect_error(cnx_chrome_setup(), "headless or headed")
  withr::local_envvar(CNX_CHROME_MODE = "headless", CNX_CHROME_WEBGPU = "")
  expect_error(cnx_chrome_setup(), "on or off")
})
