# Reproduce the clone selection in the running Viewer, export it back and
# capture the pages the figure uses.
#
#   Rscript scripts/capture_viewer.R <viewer-url> <captures-dir> <data-dir>
#
# The Viewer must run the pinned CerebroNexus commit with the T-cell data set
# (run.sh capture). Every page starts from a fresh load in headless Chromium
# (chromote) at a 1440 x 900 CSS viewport and devicePixelRatio 3, as in
# topics/interface_figures. The reference barcode sets come from
# select_clones.R; nothing here chooses cells.
#
# Writes to <data-dir>:
#   linked-view-<role>.json     the file opened in Linked views (Share > Open JSON)
#   exported_barcodes_<role>.txt the cells of Linked views' own export (Share >
#                                Download JSON) after the file was opened
#   verification.csv             reference vs export, and site counts vs the Viewer
#   viewer_steps.csv             the steps taken, with the errors seen (their seconds are printed as
#                                progress only: this topic keeps no measurements, see
#                                topics/_shared/other_topics.tsv; Viewer timings are viewer_performance's)
#   viewer_pages.json            page text recorded for the checks

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 3L) {
  stop(
    "Usage: capture_viewer.R <viewer-url> <captures-dir> <data-dir>",
    call. = FALSE
  )
}
url <- args[[1]]
out <- args[[2]]
data_dir <- args[[3]]
topic <- normalizePath(file.path(
  dirname(sub(
    "^--file=",
    "",
    grep("^--file=", commandArgs(FALSE), value = TRUE)
  )),
  ".."
))
source(file.path(topic, "..", "interface_figures", "scripts", "capture_lib.R"))

# Wider than topics/interface_figures (1024 px): at 1024 px the Linked views
# status row wraps and cuts its last coverage chip.
WIDTH <- 1440
HEIGHT <- 900
DATASET <- "Zheng et al. pan-cancer T cells (398K + TCR)"
# Outputs that stay marked "recalculating" while empty (Linked views' selected
# cells panel before any selection, in 7.0.0), so they never let the page
# look idle.
STUCK_OUTPUTS <- "coordviews_selected_cells_UI"
selected <- utils::read.csv(
  file.path(data_dir, "selected_clones.csv"),
  stringsAsFactors = FALSE
)
patient <- unique(selected$patient)
reference <- lapply(
  stats::setNames(selected$role, selected$role),
  function(role) {
    readLines(file.path(data_dir, sprintf("reference_barcodes_%s.txt", role)))
  }
)
pseudotime <- lapply(
  stats::setNames(selected$role, selected$role),
  function(role) {
    utils::read.csv(
      file.path(data_dir, sprintf("pseudotime_%s.csv", role)),
      stringsAsFactors = FALSE,
      colClasses = c(site = "character")
    )
  }
)

TIMINGS <- list()
timing <- function(step, seconds, note = "") {
  TIMINGS[[length(TIMINGS) + 1L]] <<- data.frame(
    step = step,
    seconds = round(seconds, 2),
    note = note
  )
  message(sprintf("%-45s %8.2f s %s", step, seconds, note))
}
VERIFY <- list()
# `required = FALSE` marks a recorded observation about the Viewer that does
# not fail the run.
verify <- function(
  check,
  clone,
  viewer,
  reference,
  ok = identical(viewer, reference),
  note = "",
  required = TRUE
) {
  VERIFY[[length(VERIFY) + 1L]] <<- data.frame(
    check = check,
    clone = clone,
    viewer = paste(viewer, collapse = " "),
    reference = paste(reference, collapse = " "),
    ok = ok,
    required = required,
    note = note
  )
  message(sprintf(
    "%-40s %-8s viewer=%s reference=%s %s",
    check,
    clone,
    paste(viewer, collapse = " "),
    paste(reference, collapse = " "),
    if (ok) "OK" else "MISMATCH"
  ))
}
PAGES <- list()
elapsed <- function(start) {
  as.numeric(difftime(Sys.time(), start, units = "secs"))
}

# Page errors: uncaught exceptions and console errors, recorded from the first
# script of the page on, plus visible Shiny output errors.
ERROR_HOOK <- paste0(
  "window.__cnErrors=[];",
  "window.addEventListener('error',function(e){window.__cnErrors.push('error: '+(e.message||e.type))});",
  "window.addEventListener('unhandledrejection',function(e){window.__cnErrors.push('rejection: '+String(e.reason&&e.reason.message||e.reason))});",
  "(function(){var o=console.error;console.error=function(){window.__cnErrors.push('console: '+Array.from(arguments).map(String).join(' ').slice(0,300));return o.apply(console,arguments);};})();"
)
page_errors <- function(b) {
  js(
    b,
    paste0(
      "(window.__cnErrors||[]).concat(Array.from(document.querySelectorAll('.shiny-output-error'))",
      ".filter(e=>e.offsetParent!==null&&e.innerText.trim()).map(e=>'shiny: '+e.innerText.trim().slice(0,200)))"
    )
  )
}

open_dataset <- function() {
  b <- ChromoteSession$new(width = WIDTH, height = HEIGHT)
  b$Emulation$setDeviceMetricsOverride(
    width = WIDTH,
    height = HEIGHT,
    deviceScaleFactor = 3,
    mobile = FALSE
  )
  b$Page$addScriptToEvaluateOnNewDocument(source = ERROR_HOOK)
  start <- Sys.time()
  b$Page$navigate(url)
  wait_for(
    b,
    "document.getElementById('crb_file_selector')",
    what = "the data set menu"
  )
  wait_idle(b, ignore = STUCK_OUTPUTS)
  timing("page load (default data set)", elapsed(start))
  start <- Sys.time()
  set_input(b, "crb_file_selector", DATASET)
  page_has(b, "/397,810/", 900)
  wait_idle(b, ignore = STUCK_OUTPUTS, timeout = 900)
  timing(
    "open the T-cell data set",
    elapsed(start) - 4,
    "until Shiny idle (minus the 4 s idle wait)"
  )
  b
}

page_has <- function(b, pattern, timeout = 600) {
  wait_for(
    b,
    sprintf("%s.test(document.body.innerText)", pattern),
    timeout,
    what = pattern
  )
}

# Share > Download JSON on the active page, read back from the blob the page
# hands to the browser's download.
download_config <- function(b, open_button) {
  click(b, open_button)
  wait_for(
    b,
    "document.getElementById('cv-config-download') && !document.getElementById('cv-config-download').disabled",
    timeout = 600,
    what = "the view to be ready to share"
  )
  js(
    b,
    paste0(
      "window.__cnBlobs=[];if(!window.__cnHooked){window.__cnHooked=true;var o=URL.createObjectURL;",
      "URL.createObjectURL=function(x){window.__cnBlobs.push(x);return o.call(URL,x)};}"
    )
  )
  click(b, "#cv-config-download")
  wait_for(
    b,
    "window.__cnBlobs.length>0",
    timeout = 120,
    what = "the JSON download"
  )
  text <- js(b, "window.__cnBlobs[0].text()")
  click(b, "#cv-config-close")
  jsonlite::fromJSON(text, simplifyVector = FALSE)
}

# Share > Open JSON with a file; returns the seconds until the Viewer reports
# the file as applied.
open_config <- function(b, open_button, file) {
  click(b, open_button)
  wait_for(
    b,
    "document.getElementById('cv-config-download') && !document.getElementById('cv-config-download').disabled",
    timeout = 600,
    what = "the view to be ready to open a file"
  )
  js(
    b,
    "document.getElementById('cv-config-status').className='cv-config-status'"
  )
  start <- Sys.time()
  upload_file(b, "#coordviews_config_upload", file)
  wait_for(
    b,
    "/is-(success|error)/.test(document.getElementById('cv-config-status').className)",
    timeout = 300,
    what = paste("opening", basename(file))
  )
  seconds <- elapsed(start)
  status <- js(b, "document.getElementById('cv-config-status').innerText")
  if (
    grepl(
      "is-error",
      js(b, "document.getElementById('cv-config-status').className")
    )
  ) {
    stop("The Viewer refused ", basename(file), ": ", status, call. = FALSE)
  }
  click(b, "#cv-config-close")
  list(seconds = seconds, status = status, start = start)
}

write_config <- function(config, cells, file, source = NULL) {
  config$created_at <- format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  config$selection$cells <- as.list(cells)
  config$selection["geometry"] <- list(NULL) # present and null: no drawn region
  if (!is.null(source)) {
    config$selection$source <- source
  }
  jsonlite::write_json(
    config,
    file,
    auto_unbox = TRUE,
    pretty = TRUE,
    null = "null"
  )
  file
}

# Numbers on the Linked views status row: selected count, the per-view
# coverage chips and the composition panel by the active colouring.
linked_status <- function(b) {
  selbar <- js(b, "document.getElementById('cv-selbar').innerText")
  text <- js(b, "document.body.innerText")
  # "Composition by tissue_site" / "T" / "24" before 8.5; since then
  # "Selected cells · by tissue_site" / "T" / "24 · 71%".
  head <- "(?:Composition|Selected cells \\x{00b7}) by tissue_site\\n"
  composition <- regmatches(
    text,
    regexpr(
      paste0(head, "(?:[TNPL]\\n[0-9,]+(?: \\x{00b7} [0-9.]+%)?\\n)+"),
      text,
      perl = TRUE
    )
  )
  sites <- if (length(composition)) {
    parts <- strsplit(
      sub(paste0("^", head), "", composition, perl = TRUE),
      "\n",
      fixed = TRUE
    )[[1]]
    stats::setNames(
      as.integer(gsub(",", "", sub(" .*$", "", parts[c(FALSE, TRUE)]))),
      parts[c(TRUE, FALSE)]
    )
  } else {
    integer()
  }
  chip <- function(name) {
    m <- regmatches(
      selbar,
      regexpr(paste0(name, " ([0-9,]+)"), selbar, perl = TRUE)
    )
    if (length(m)) {
      as.integer(gsub("[^0-9]", "", sub(name, "", m)))
    } else {
      NA_integer_
    }
  }
  list(
    selbar = selbar,
    selected = as.integer(gsub(",", "", sub("\\n.*", "", selbar))),
    umap = chip("HARMONY_UMAP"),
    trajectory = chip("Trajectory"),
    tcr = chip("TCR"),
    sites = sites
  )
}

## ---- Linked views: open the reference set, read the status, export -----------

b <- open_dataset()
show_tab(b, "coordinated_views")
start <- Sys.time()
wait_for(
  b,
  "document.getElementById('cv-config-download') && !document.getElementById('cv-config-download').disabled",
  timeout = 600,
  what = "the linked views to finish loading"
)
wait_idle(b, ignore = STUCK_OUTPUTS, 4, 600)
timing("Linked views: first open (3 panels)", elapsed(start) - 4)
start <- Sys.time()
set_input(b, "cv-pick-color", "tissue_site")
wait_idle(b, ignore = STUCK_OUTPUTS, 4, 600)
timing("Linked views: colour by tissue_site", elapsed(start) - 4)
template <- download_config(b, "#cv-config-open")

# Control first, so the primary clone is the open selection at the end.
for (role in rev(selected$role)) {
  cells <- reference[[role]]
  file <- write_config(
    template,
    cells,
    file.path(data_dir, sprintf("linked-view-%s.json", role)),
    source = sprintf("Reference barcode set (%s clone)", role)
  )
  opened <- open_config(b, "#cv-config-open", file)
  wait_for(
    b,
    sprintf(
      "/^%d\\b/.test(document.getElementById('cv-selbar').innerText)",
      length(cells)
    ),
    timeout = 300,
    what = "the status row"
  )
  to_status <- elapsed(opened$start)
  js(
    b,
    "new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r(true))))"
  )
  to_frame <- elapsed(opened$start)
  wait_idle(b, ignore = STUCK_OUTPUTS, 4, 600)
  timing(
    sprintf(
      "Linked views: open %d-cell reference set (%s)",
      length(cells),
      role
    ),
    opened$seconds,
    "file input to 'Restored' message"
  )
  timing(
    sprintf("Linked views: to status row and next frame (%s)", role),
    to_frame,
    sprintf("status row at %.2f s", to_status)
  )
  status <- linked_status(b)
  PAGES[[paste0("linked-", role)]] <- status
  capture(b, sprintf("tcell-linked-%s", role), out)
  # Coverage of each linked view: the trajectory holds only CD8 cells of the
  # continuum.
  on_path <- sum(!is.na(pseudotime[[role]]$pseudotime))
  verify("selected cells (status row)", role, status$selected, length(cells))
  verify("cells shown in harmony_umap", role, status$umap, length(cells))
  verify("cells shown in the trajectory", role, status$trajectory, on_path)
  verify("cells shown in the clone view (TCR)", role, status$tcr, length(cells))
  row <- selected[selected$role == role, ]
  expected_sites <- unlist(row[c("T", "N", "P", "L")])
  expected_sites <- expected_sites[expected_sites > 0]
  verify(
    "cells per site (composition panel)",
    role,
    status$sites[sort(names(status$sites))],
    expected_sites[sort(names(expected_sites))]
  )
  # Linked views' own export of the opened selection.
  exported <- unlist(download_config(b, "#cv-config-open")$selection$cells)
  writeLines(
    exported,
    file.path(data_dir, sprintf("exported_barcodes_%s.txt", role))
  )
  verify(
    "exported vs reference: missing",
    role,
    length(setdiff(cells, exported)),
    0L
  )
  verify(
    "exported vs reference: extra",
    role,
    length(setdiff(exported, cells)),
    0L
  )
  verify("exported: duplicated", role, sum(duplicated(exported)), 0L)
  verify("exported: count", role, length(exported), length(cells))
}
# Focus on the primary clone's cells: at 398K cells a 34-cell selection is
# hard to see in the full views.
click(b, "#cv-zsel")
wait_idle(b, ignore = STUCK_OUTPUTS, 4, 600)
capture(b, "tcell-linked-primary-focus", out)
errors_linked <- page_errors(b)
b$close()

## ---- Immune repertoire: Clone Sharing and Compare ---------------------------

b <- open_dataset()
show_tab(b, "immune_repertoire")
wait_idle(b, ignore = STUCK_OUTPUTS, 6, 600)
show_tab(b, "Clone Sharing")
wait_idle(b, ignore = STUCK_OUTPUTS, 6, 600)
start <- Sys.time()
set_input(b, "ir_sharing_unit", "tissue_site")
wait_idle(b, ignore = STUCK_OUTPUTS, 4, 600)
set_input(b, "ir_groupBy", "patient")
page_has(b, "/Shared across groups/", 600)
wait_idle(b, ignore = STUCK_OUTPUTS, 6, 600)
timing("Clone Sharing: unit tissue_site, group patient", elapsed(start) - 6)
capture(b, "tcell-clone-sharing", out)
PAGES$clone_sharing <- js(
  b,
  "document.getElementById('ir_plot_cloneSharing').innerText"
)
# Clone Sharing has no sample filter in this version; Compare restricts the
# samples to the patient's own (T, N, P) and follows the CTaa clones.
show_tab(b, "Compare")
wait_idle(b, ignore = STUCK_OUTPUTS, 6, 600)
start <- Sys.time()
# The grouping is shared with Clone Sharing; Compare by samples needs none.
set_input(b, "ir_groupBy", "")
wait_idle(b, ignore = STUCK_OUTPUTS, 4, 600)
set_input(b, "ir_cloneCall", "aa")
samples <- paste0(patient, " (", c("T", "N", "P"), ")")
set_input(b, "ir_compare_samples", as.list(samples))
wait_for(
  b,
  "document.querySelectorAll('#ir_plot_clonalCompare .legendtext').length > 0",
  timeout = 900,
  what = "the Compare plot"
)
wait_idle(b, ignore = STUCK_OUTPUTS, 6, 900)
timing("Compare: patient T/N/P, clone call aa", elapsed(start) - 6)
chosen_samples <- unlist(js(
  b,
  "document.getElementById('ir_compare_samples').selectize.getValue()"
))
verify(
  "Compare: samples shown",
  "primary",
  chosen_samples,
  samples,
  required = FALSE
)
capture(b, "tcell-compare", out)
legend <- unlist(js(
  b,
  "Array.from(document.querySelectorAll('#ir_plot_clonalCompare .legendtext')).map(e=>e.textContent)"
))
PAGES$compare <- legend
for (role in selected$role) {
  ctaa <- selected$CTaa[selected$role == role]
  hit <- which(startsWith(legend, ctaa))
  verify(
    sprintf("Compare: rank among the top %d clones", length(legend)),
    role,
    if (length(hit)) hit[[1]] else NA_integer_,
    if (length(hit)) hit[[1]] else NA_integer_,
    ok = length(hit) > 0,
    required = FALSE,
    note = if (length(hit)) legend[[hit[[1]]]] else "not among the top clones"
  )
}
errors_ir <- page_errors(b)
b$close()

## ---- Trajectory page: the primary clone highlighted -------------------------

b <- open_dataset()
show_tab(b, "trajectory")
start <- Sys.time()
page_has(b, "/view with 159858 points/", 900)
wait_idle(b, ignore = STUCK_OUTPUTS, 4, 600)
timing("Trajectory page: first open", elapsed(start) - 4)
set_input(b, "trajectory_point_color", "tissue_site")
wait_idle(b, ignore = STUCK_OUTPUTS, 4, 600)
traj_share <- js(
  b,
  paste0(
    "(function(){var s=Array.from(document.querySelectorAll('#shiny-tab-trajectory button')).filter(b=>/Share/.test(b.innerText));",
    "if(!s.length) return null; s[0].setAttribute('data-cn-share','1'); return true;})()"
  )
)
if (!isTRUE(traj_share)) {
  stop("No Share button on the Trajectory page.", call. = FALSE)
}
traj_template <- download_config(b, "[data-cn-share='1']")
role <- "primary"
on_path <- sum(!is.na(pseudotime[[role]]$pseudotime))
file <- write_config(
  traj_template,
  reference[[role]],
  file.path(data_dir, sprintf("trajectory-view-%s.json", role))
)
traj_shown <- function() {
  as.integer(sub(
    ".*; ([0-9]+) selected.*",
    "\\1",
    js(
      b,
      "(document.getElementById('shiny-tab-trajectory').innerText.match(/view with[^\\n]*/)||[''])[0]"
    )
  ))
}
open_on_trajectory <- function(label) {
  opened <- open_config(b, "[data-cn-share='1']", file)
  Sys.sleep(3)
  wait_idle(b, ignore = STUCK_OUTPUTS, 4, 600)
  shown <- traj_shown()
  timing(
    sprintf(
      "Trajectory page: open %d-cell set (%s)",
      length(reference[[role]]),
      label
    ),
    opened$seconds,
    sprintf("%s; page reports %d selected", opened$status, shown)
  )
  list(shown = shown, status = opened$status)
}
# v6.0.0 reported a selection opened on a fresh Trajectory page as restored but
# showed none (0 selected); the fresh page is checked first and kept as its own
# row, and only then retried after one drag on the plot.
fresh <- open_on_trajectory("fresh page")
fresh_again <- open_on_trajectory("fresh page, second try")
verify(
  "trajectory page, fresh: selected cells shown",
  role,
  fresh_again$shown,
  on_path,
  required = FALSE,
  note = sprintf("Viewer message: '%s'", fresh_again$status)
)
# The same file after one drag selection on the plot and Clear (what a user
# does first on the page).
if (fresh_again$shown != on_path) {
  box <- js(
    b,
    "(function(){var r=document.querySelector('[aria-label=\"CD8_T_exhaustion_continuum cell view\"]').getBoundingClientRect();return {x:r.left,y:r.top,w:r.width,h:r.height};})()"
  )
  x0 <- box$x + box$w * 0.45
  y0 <- box$y + box$h * 0.5
  b$Input$dispatchMouseEvent(
    type = "mousePressed",
    x = x0,
    y = y0,
    button = "left",
    clickCount = 1
  )
  for (k in 1:5) {
    b$Input$dispatchMouseEvent(
      type = "mouseMoved",
      x = x0 + 8 * k,
      y = y0 + 6 * k,
      button = "left"
    )
  }
  b$Input$dispatchMouseEvent(
    type = "mouseReleased",
    x = x0 + 40,
    y = y0 + 30,
    button = "left",
    clickCount = 1
  )
  wait_idle(b, ignore = STUCK_OUTPUTS, 3, 300)
  dragged <- traj_shown()
  click(b, "#trajectory_projection_clear_selection")
  wait_idle(b, ignore = STUCK_OUTPUTS, 3, 300)
  after <- open_on_trajectory(sprintf(
    "after a %d-cell drag selection and Clear",
    dragged
  ))
} else {
  after <- fresh_again
}
verify(
  "trajectory page: selected cells shown",
  role,
  after$shown,
  on_path,
  note = sprintf("Viewer message: '%s'", after$status)
)
traj_text <- js(
  b,
  "document.getElementById('trajectory_projection_selection_active').innerText"
)
PAGES$trajectory <- list(
  active = traj_text,
  fresh = fresh_again$shown,
  after_interaction = after$shown
)
capture(b, "tcell-trajectory-primary", out)
errors_traj <- page_errors(b)
b$close()

## ---- records ------------------------------------------------------------------

errors <- c(
  paste("linked:", unlist(errors_linked)),
  paste("immune repertoire:", unlist(errors_ir)),
  paste("trajectory:", unlist(errors_traj))
)
errors <- errors[!grepl(":\\s*$", errors)]
steps <- do.call(rbind, TIMINGS)[, c("step", "note")]
steps <- rbind(
  steps,
  data.frame(
    step = "page errors seen",
    note = if (length(errors)) paste(errors, collapse = " | ") else "none"
  )
)
utils::write.csv(
  steps,
  file.path(data_dir, "viewer_steps.csv"),
  row.names = FALSE
)
verification <- do.call(rbind, VERIFY)
utils::write.csv(
  verification,
  file.path(data_dir, "verification.csv"),
  row.names = FALSE
)
renderer <- tryCatch(
  {
    b <- ChromoteSession$new()
    r <- js(
      b,
      paste0(
        "(function(){var c=document.createElement('canvas').getContext('webgl2');",
        "var d=c&&c.getExtension('WEBGL_debug_renderer_info');",
        "return {webgl2:!!c, renderer:d?c.getParameter(d.UNMASKED_RENDERER_WEBGL):null, webgpu:!!navigator.gpu, ua:navigator.userAgent};})()"
      )
    )
    b$close()
    r
  },
  error = function(e) list(error = conditionMessage(e))
)
jsonlite::write_json(
  c(PAGES, list(browser = renderer)),
  file.path(data_dir, "viewer_pages.json"),
  auto_unbox = TRUE,
  pretty = TRUE,
  null = "null"
)
if (!all(verification$ok[verification$required])) {
  message("Some checks failed; see verification.csv.")
  quit(status = 1L)
}
message("All ", nrow(verification), " checks passed.")
