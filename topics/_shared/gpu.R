# Chrome on the machine's GPU, for every measurement that times what the browser draws. One place for the Chrome
# arguments, for how Chrome is started and for the rule that tells a hardware renderer from a software one.
# gpu_check.R and gpu_check.py apply it before a measurement and in run_all.sh --check.
#
# The Viewer draws its points with WebGPU when Chrome gives it an adapter, else with WebGL2 (cell_points_gpu.js), so
# the API that counts is the one the Viewer will take, and it has to run on the GPU. Chrome is started headless when
# that works (Windows, Linux drivers that give headless Chrome the GPU), else with a window (WSL: Mesa's D3D12 driver
# needs a display). WebGPU is turned on unless its adapter is a software one (WSL has no Vulkan driver for the GPU:
# WebGPU there is SwiftShader, while WebGL reaches the GPU through D3D12); without it the Viewer takes WebGL2.
# The choice is made once per run and passed on in CNX_CHROME_MODE (headless or headed) and CNX_CHROME_WEBGPU (on or
# off).

# chromote's arguments without --disable-gpu (chromote turns the GPU off by default). Where Chrome does not draw
# through Direct3D (Windows), WebGL goes through ANGLE on OpenGL: the Vulkan path gives WebGPU, but its canvas comes
# out blank in screenshots. PERF_CHROME_ARGS adds arguments, e.g. "--use-adapter-luid=0,84313" for a second GPU.
cnx_chrome_gpu_args <- function(
  webgpu = Sys.getenv("CNX_CHROME_WEBGPU", "on") != "off"
) {
  a <- c(
    setdiff(chromote::default_chrome_args(), "--disable-gpu"),
    "--ignore-gpu-blocklist"
  )
  if (webgpu) {
    a <- c(a, "--enable-unsafe-webgpu")
  }
  if (.Platform$OS.type != "windows") {
    a <- c(a, "--use-gl=angle", "--use-angle=gl")
  }
  extra <- Sys.getenv("PERF_CHROME_ARGS", "")
  if (nzchar(extra)) {
    a <- c(a, strsplit(extra, " ", fixed = TRUE)[[1L]])
  }
  a
}

# TRUE when a renderer (WebGL) or adapter (WebGPU) is missing or draws in software (SwiftShader, llvmpipe, lavapipe,
# softpipe, the Microsoft Basic Render Driver, a WebGPU fallback adapter): timings taken with it say nothing about a
# machine with a GPU.
cnx_software_renderer <- function(renderer) {
  length(renderer) != 1L ||
    is.na(renderer) ||
    !nzchar(renderer) ||
    startsWith(renderer, "none") ||
    grepl(
      "^unknown$|swiftshader|llvmpipe|lavapipe|softpipe|basic render|software|fallback adapter",
      renderer,
      ignore.case = TRUE
    )
}

# The API the Viewer takes and what it draws on: WebGPU when there is an adapter, else WebGL2.
cnx_gpu_effective <- function(probe) {
  if (!is.null(probe$webgpu) && !startsWith(probe$webgpu, "none")) {
    list(api = "WebGPU", renderer = probe$webgpu)
  } else {
    list(api = "WebGL", renderer = probe$webgl)
  }
}

# Chrome can open a window: always on Windows, elsewhere with a display (X11 or Wayland; WSLg gives WSL one).
cnx_has_display <- function() {
  .Platform$OS.type == "windows" ||
    nzchar(Sys.getenv("DISPLAY")) ||
    nzchar(Sys.getenv("WAYLAND_DISPLAY"))
}

# The first way of starting Chrome on which the Viewer's API runs on the GPU: headless with WebGPU, headless without,
# with a window with WebGPU, with a window without. `probe(mode, webgpu)` returns list(webgl, webgpu) for a Chrome
# started that way. Returns mode, webgpu, api and renderer, or mode NA and what was tried.
cnx_pick_chrome <- function(probe, display = cnx_has_display()) {
  tried <- character()
  for (mode in c("headless", "headed")) {
    if (mode == "headed" && !display) {
      tried <- c(tried, "with a window: no display")
      next
    }
    for (webgpu in c(TRUE, FALSE)) {
      e <- cnx_gpu_effective(probe(mode, webgpu))
      if (!cnx_software_renderer(e$renderer)) {
        return(list(
          mode = mode,
          webgpu = webgpu,
          api = e$api,
          renderer = e$renderer
        ))
      }
      tried <- c(
        tried,
        sprintf(
          "%s, WebGPU %s: %s %s",
          if (mode == "headless") "headless" else "with a window",
          if (webgpu) "on" else "off",
          e$api,
          e$renderer
        )
      )
    }
  }
  list(
    mode = NA_character_,
    webgpu = NA,
    api = NA_character_,
    renderer = paste(tried, collapse = "; ")
  )
}

# The Chrome of this run: CNX_CHROME_MODE and CNX_CHROME_WEBGPU when set (a run decides once and its sessions inherit
# them), else decided now and set. Stops when the Viewer's API has no hardware GPU in any way of starting Chrome.
cnx_chrome_setup <- function() {
  m <- Sys.getenv("CNX_CHROME_MODE", "")
  w <- Sys.getenv("CNX_CHROME_WEBGPU", "")
  if (nzchar(m) || nzchar(w)) {
    if (!m %in% c("headless", "headed") || !w %in% c("on", "off")) {
      stop(
        "CNX_CHROME_MODE must be headless or headed and CNX_CHROME_WEBGPU on or off (got '",
        m,
        "', '",
        w,
        "')",
        call. = FALSE
      )
    }
    return(list(mode = m, webgpu = w == "on"))
  }
  p <- cnx_pick_chrome(function(mode, webgpu) {
    cnx_gpu_probe(cnx_chrome_gpu_args(webgpu), mode)
  })
  if (is.na(p$mode)) {
    stop(cnx_no_gpu_message(p$renderer), call. = FALSE)
  }
  Sys.setenv(
    CNX_CHROME_MODE = p$mode,
    CNX_CHROME_WEBGPU = if (p$webgpu) "on" else "off"
  )
  p
}

cnx_chrome_mode <- function() cnx_chrome_setup()$mode

cnx_no_gpu_message <- function(tried) {
  paste0(
    "Chrome has no hardware GPU here (",
    tried,
    "). Timings of what the browser draws need one: install the GPU driver; in WSL or on a Linux desktop Chrome ",
    "reaches the GPU with a window, so run with a display; a virtual machine usually has no GPU for Chrome."
  )
}

# Start Chrome for chromote. Headless through chromote's own start: a headless Chrome that processx starts with its
# own profile and an about:blank tab captures screenshots about 45 ms slower per frame on Windows (measured
# 2026-12-01, 131 vs 86 ms), so the timings would not be those of the earlier runs. With a window through processx
# and a remote connection, because chromote always starts Chrome headless. Returns the Browser for Chromote$new(),
# Chrome's process id (for the memory sampler) and stop(). Chrome is started without R's LD_LIBRARY_PATH: R puts
# its own and the system's library folders first, and in WSL that keeps Mesa's D3D12 driver from the GPU (Chrome
# then has no WebGL). A start that does not open the debugging port within `wait_s` is tried again on another
# port, up to `tries` times; what Chrome wrote to stderr on each failed start is printed (to stderr, so into the
# session's log).
cnx_chrome_start <- function(
  args = cnx_chrome_gpu_args(),
  mode = cnx_chrome_mode(),
  tries = 3L,
  wait_s = 60
) {
  old <- Sys.getenv("LD_LIBRARY_PATH", NA_character_)
  if (!is.na(old)) {
    Sys.unsetenv("LD_LIBRARY_PATH")
    on.exit(Sys.setenv(LD_LIBRARY_PATH = old), add = TRUE)
  }
  headless <- identical(mode, "headless")
  if (!headless && !any(startsWith(args, "--window-size="))) {
    args <- c(args, "--window-size=1920,1200")
  }
  why <- character()
  for (i in seq_len(tries)) {
    ch <- if (headless) {
      cnx_chrome_launch_headless(args, wait_s)
    } else {
      cnx_chrome_launch(args, wait_s)
    }
    if (is.null(ch$why)) {
      return(ch)
    }
    why <- c(why, sprintf("start %d of %d: %s", i, tries, ch$why))
    message("Chrome did not start (", mode, "), ", why[[length(why)]])
  }
  stop(
    "Chrome did not open its debugging port in ",
    tries,
    " starts:
",
    paste(
      why,
      collapse = "
"
    ),
    call. = FALSE
  )
}

# One headless start through chromote: list(browser, pid, stop), else list(why) with chromote's error and the end
# of what Chrome wrote to stderr. chromote leaves the Chrome of a failed start running; it is stopped here.
cnx_chrome_launch_headless <- function(args, wait_s) {
  t0 <- Sys.time()
  op <- options(chromote.timeout = wait_s)
  on.exit(options(op), add = TRUE)
  br <- tryCatch(chromote::Chrome$new(args = args), error = function(e) e)
  if (!inherits(br, "error")) {
    return(list(
      browser = br,
      pid = br$get_process()$get_pid(),
      stop = function() try(br$close(), silent = TRUE)
    ))
  }
  for (k in ps::ps_children(ps::ps_handle())) {
    started <- tryCatch(ps::ps_create_time(k), error = function(e) NULL)
    if (
      !is.null(started) &&
        started >= t0 - 1 &&
        grepl("^chrome", ps::ps_name(k), ignore.case = TRUE)
    ) {
      try(
        ps::ps_kill(c(list(k), ps::ps_children(k, recursive = TRUE))),
        silent = TRUE
      )
    }
  }
  logs <- file.info(list.files(
    tempdir(),
    "^chrome-.*-stderr[.]log$",
    full.names = TRUE
  ))
  logs <- logs[logs$mtime >= t0 - 1, , drop = FALSE]
  err <- if (nrow(logs)) {
    readLines(rownames(logs)[which.max(logs$mtime)], warn = FALSE)
  } else {
    character()
  }
  list(
    why = paste0(
      conditionMessage(br),
      if (length(err)) {
        paste0(
          "; Chrome's stderr:
  ",
          paste(
            utils::tail(err, 15),
            collapse = "
  "
          )
        )
      } else {
        "; Chrome wrote nothing to stderr"
      }
    )
  )
}

# One start of Chrome with a window and `args`: list(browser, pid, stop) once its debugging port answers, else list(why) with
# the reason and the end of what Chrome wrote to stderr (Chrome is stopped and its files removed).
cnx_chrome_launch <- function(args, wait_s) {
  port <- httpuv::randomPort()
  profile <- tempfile("cnx-chrome-")
  dir.create(profile)
  log <- paste0(profile, "-stderr.log")
  p <- processx::process$new(
    chromote::find_chrome(),
    c(
      args,
      sprintf("--remote-debugging-port=%d", port),
      paste0("--user-data-dir=", profile),
      "--no-first-run",
      "--no-default-browser-check",
      "about:blank"
    ),
    stdout = NULL,
    stderr = log,
    cleanup_tree = TRUE
  )
  stop_it <- function() {
    try(p$kill_tree(), silent = TRUE)
    unlink(c(profile, log), recursive = TRUE)
  }
  t0 <- Sys.time()
  repeat {
    up <- tryCatch(
      length(readLines(
        sprintf("http://127.0.0.1:%d/json/version", port),
        warn = FALSE
      )) >
        0L,
      error = function(e) FALSE,
      warning = function(w) FALSE
    )
    if (up) {
      return(list(
        browser = chromote::ChromeRemote$new(host = "127.0.0.1", port = port),
        pid = p$get_pid(),
        stop = stop_it
      ))
    }
    waited <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
    if (!p$is_alive() || waited > wait_s) {
      what <- if (p$is_alive()) {
        sprintf("port %d not open after %.0f s", port, waited)
      } else {
        sprintf(
          "Chrome exited (status %s) after %.0f s",
          p$get_exit_status(),
          waited
        )
      }
      try(p$kill_tree(), silent = TRUE)
      err <- tryCatch(readLines(log, warn = FALSE), error = function(e) {
        character()
      })
      unlink(c(profile, log), recursive = TRUE)
      return(list(
        why = paste0(
          what,
          if (length(err)) {
            paste0(
              "; Chrome's stderr:\n  ",
              paste(utils::tail(err, 15), collapse = "\n  ")
            )
          } else {
            "; Chrome wrote nothing to stderr"
          }
        )
      ))
    }
    Sys.sleep(0.2)
  }
}

# The WebGL renderer and the WebGPU adapter (high-performance, as the Viewer asks for it) of a fresh Chrome started
# with `args` in `mode`, on a page of http://127.0.0.1 (WebGPU needs a secure page; the page is served from httpuv's
# own thread, so it answers while chromote waits).
cnx_gpu_probe <- function(args = cnx_chrome_gpu_args(), mode = "headless") {
  site <- tempfile("cnx-gpu-page-")
  dir.create(site)
  writeLines("<!doctype html><title>gpu</title>", file.path(site, "index.html"))
  port <- httpuv::randomPort()
  srv <- httpuv::startServer(
    "127.0.0.1",
    port,
    list(staticPaths = list("/" = site))
  )
  on.exit(
    {
      httpuv::stopServer(srv)
      unlink(site, recursive = TRUE)
    },
    add = TRUE
  )
  ch <- tryCatch(cnx_chrome_start(args, mode), error = function(e) e)
  if (inherits(ch, "error")) {
    none <- paste0("none (", conditionMessage(ch), ")")
    return(list(webgl = none, webgpu = none))
  }
  on.exit(ch$stop(), add = TRUE, after = FALSE)
  cm <- chromote::Chromote$new(browser = ch$browser)
  on.exit(try(cm$close(), silent = TRUE), add = TRUE, after = FALSE)
  b <- chromote::ChromoteSession$new(parent = cm)
  b$Page$navigate(sprintf("http://127.0.0.1:%d/", port))
  Sys.sleep(0.5)
  v <- b$Runtime$evaluate(
    paste0(
      "(async function(){var o={},g=document.createElement('canvas').getContext('webgl2');o.webgl='none';",
      "if(g){var x=g.getExtension('WEBGL_debug_renderer_info');",
      "o.webgl=x?g.getParameter(x.UNMASKED_RENDERER_WEBGL):g.getParameter(g.RENDERER);}",
      "o.webgpu='none';if(navigator.gpu){try{var a=await navigator.gpu.requestAdapter({powerPreference:'high-performance'});",
      "if(a){var i=a.info||{};var fb=i.isFallbackAdapter===undefined?a.isFallbackAdapter:i.isFallbackAdapter;",
      "o.webgpu=[i.vendor,i.architecture,i.description].filter(Boolean).join(' ')+(fb?' (fallback adapter)':'');",
      "if(!o.webgpu.trim())o.webgpu='unknown';}}catch(e){}}",
      "return JSON.stringify(o);})()"
    ),
    awaitPromise = TRUE
  )$result$value
  jsonlite::fromJSON(v)
}
