# Machine checks shared by the measurement topics: the platform, the machine facts for the run record,
# the whole-machine idle gate and the CPU canary. (The Viewer sampler is in
# viewer_performance/archive/harness-blackbox-v10.)

on_windows <- .Platform$OS.type == "windows"

r_bin <- function(name) {
  file.path(R.home("bin"), if (on_windows) paste0(name, ".exe") else name)
}

# CPU canary: the time (ms) of a fixed single-threaded computation, the fastest of `reps`. It moves when the
# machine is busy with something else, changes its clock frequency or is throttled. About half a second per
# repetition, so that the timer's resolution (10 to 16 ms on Windows) is a few percent of it.
canary_ms <- function(reps = 5L) {
  work <- function() {
    x <- 0
    for (j in seq_len(2e7)) {
      x <- x + sqrt(j)
    }
    x
  }
  min(vapply(seq_len(reps), function(i) system.time(work())[["elapsed"]], 0)) *
    1000
}

# Share (percent) of all CPUs of the machine that was in use over `window_s` seconds, whoever used it. NA
# without the ps package.
host_cpu_pct <- function(window_s = 1) {
  if (!requireNamespace("ps", quietly = TRUE)) {
    return(NA_real_)
  }
  a <- ps::ps_system_cpu_times()
  Sys.sleep(window_s)
  d <- ps::ps_system_cpu_times() - a
  busy <- d[["user"]] + d[["system"]]
  total <- busy + d[["idle"]]
  if (!is.finite(total) || total <= 0) NA_real_ else 100 * busy / total
}

# Wait for an idle machine: `need` windows of one second in a row below `thr` percent. Returns the seconds
# waited before that stretch began, the mean of the stretch and idle = TRUE; after `max_s` seconds without one,
# the last reading and idle = FALSE; idle = NA when the machine's CPU cannot be read.
wait_host_idle <- function(
  thr = host_idle_pct,
  need = quiet_need_s,
  max_s = host_idle_max_s
) {
  t0 <- Sys.time()
  run <- numeric()
  repeat {
    p <- host_cpu_pct(1)
    if (is.na(p)) {
      return(list(waited_s = 0, cpu_pct = NA_real_, idle = NA))
    }
    run <- if (p < thr) c(run, p) else numeric()
    waited <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
    if (length(run) >= need) {
      return(list(
        waited_s = max(0, waited - need),
        cpu_pct = mean(run),
        idle = TRUE
      ))
    }
    if (waited > max_s + need) {
      return(list(waited_s = waited, cpu_pct = p, idle = FALSE))
    }
  }
}

# "windows", "linux-wsl", "linux", or NA (not supported).
platform_name <- function() {
  if (on_windows) {
    return("windows")
  }
  if (!file.exists("/proc/version")) {
    return(NA_character_)
  }
  if (
    grepl(
      "microsoft",
      paste(readLines("/proc/version", warn = FALSE), collapse = " "),
      ignore.case = TRUE
    )
  ) {
    "linux-wsl"
  } else {
    "linux"
  }
}

powershell <- function(lines) {
  ps1 <- tempfile(fileext = ".ps1")
  writeLines(lines, ps1)
  on.exit(unlink(ps1))
  suppressWarnings(system2(
    "powershell.exe",
    c("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ps1),
    stdout = TRUE,
    stderr = FALSE
  ))
}

# OS, CPU, memory and GPU of the machine, for the manifest.
machine_facts <- function() {
  first <- function(x) if (length(x)) x[[1L]] else NA_character_
  if (on_windows) {
    x <- powershell(c(
      "$o = Get-CimInstance Win32_OperatingSystem",
      "(Get-CimInstance Win32_Processor | Select-Object -First 1).Name",
      "$o.Caption + ' ' + $o.Version",
      "[math]::Round($o.TotalVisibleMemorySize / 1024)",
      "(Get-CimInstance Win32_VideoController | ForEach-Object { $_.Name }) -join ' / '"
    ))
    x <- c(x, rep(NA_character_, 4L))
    return(list(
      cpu = trimws(x[[1L]]),
      os = x[[2L]],
      mem_total_mib = x[[3L]],
      gpu = x[[4L]]
    ))
  }
  rd <- function(f, key) {
    first(grep(key, readLines(f, warn = FALSE), value = TRUE))
  }
  list(
    cpu = sub("^.*: ", "", rd("/proc/cpuinfo", "^model name")),
    os = first(suppressWarnings(system2("uname", "-sr", stdout = TRUE))),
    mem_total_mib = round(
      as.numeric(sub(
        "[^0-9]*([0-9]+).*",
        "\\1",
        rd("/proc/meminfo", "^MemTotal")
      )) /
        1024
    ),
    gpu = "none (software rendering)"
  )
}
