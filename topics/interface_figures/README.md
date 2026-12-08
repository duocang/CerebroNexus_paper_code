# Interface figures

- **Version**: `--ref`
- **Platform**: Windows (Git Bash) or Linux
- **Run**: `bash topics/interface_figures/run.sh help`
- **Results**: `results/` (one current run, `manifest.tsv`)
- **Figures**: `figures/`

Figures 1–7 and Supplementary Figures S1–S3 of the manuscript: screenshots of the CerebroNexus Viewer and Builder, and panels redrawn from the same data. Every screenshot is taken by a script from a fresh page, every count the figures quote is computed from the data and checked against the captured pages, and every figure is checked against the Genome Biology figure rules. Nothing is captured or cropped by hand, and no count is typed into a script.

## Run

`run.sh redraw` draws and checks the figures from what is committed under `results/` (the plot inputs in `results/inputs/`, the captures in `results/captures/`, `results/checks.json`): it needs neither the large data nor CerebroNexus, only R with the plotting packages, Arial and poppler. `run.sh figures` and `all` make `results/inputs/` again from the large data and refuse a file over 90 MB.

```bash
CEREBRO_LARGE_CACHE=/path/to/large-examples bash topics/interface_figures/run.sh          # data, selections, capture, figures, checks
CEREBRO_LARGE_CACHE=/path/to/large-examples bash topics/interface_figures/run.sh capture  # up to the captures
CEREBRO_LARGE_CACHE=/path/to/large-examples bash topics/interface_figures/run.sh figures  # redraw from the stored captures
```

`CEREBRO_LARGE_CACHE` is the folder that `run-demo.R` of the measured revision fills with the Ren COVID-19, 10x E18 and Allen whole mouse brain MERFISH demo data sets (see `data-raw/large-demo/README.md` in CerebroNexus; about 55 GB of prepared files plus 75 GB of sources). `run.sh`:

1. makes a source snapshot of the pinned commit with `git archive` into `INTERFACE_WORK` (default `~/.cache/cerebronexus-interface`), from the CerebroNexus checkout, `--cerebro-repo DIR` or `CEREBRONEXUS_REPO` (required, no default), and installs it into a library there; every R step then uses `library(CerebroNexus)` of that installation (no source-tree paths);
2. runs `run-demo.R --data=1m,ren,allen --prepare-only`, which builds what is missing or out of date (the E18 data set is rebuilt when the recipe version changes) and downloads nothing that is complete;
3. runs `scripts/prepare_inputs.R` (selections, counts, plot inputs), starts the Viewer (`run-demo.R --data=1m,ren,allen`, with `R_BROWSER=true` because the launcher always opens a browser) and the Builder (`launchCerebroBuilder()`), captures, draws the figures and runs the checks.

It needs R with `chromote`, `rhdf5`, `HDF5Array`, `qs2`, `scRepertoire`, `ggplot2`, `patchwork`, `ggrastr`, `svglite`, `ragg`, `png`, `digest` and what CerebroNexus imports, Chrome or Chromium, poppler (`pdfinfo`, `pdffonts`, `pdfimages`), git and Arial (the Windows font folder is used when the system has none). All steps run with `LC_ALL=en_US.UTF-8`; under the C locale the Viewer prints UTF-8 punctuation as escapes.

## Software

The revision is the one `--ref` names (no default): the Viewer and the Builder are captured from that one commit, and `results/manifest.tsv` records it. To move the figures to a newer CerebroNexus, run `run.sh all --ref <newer>` again. The commit must be in the CerebroNexus checkout, `--cerebro-repo DIR` or `CEREBRONEXUS_REPO` (required, no default).

## Captures

All captures use Chromium through `chromote` at a 1024 × 720 CSS viewport and devicePixelRatio 3 (3072 × 2160 px PNG); the Xenium Spatial page uses 1024 × 960 so the plot fits below its controls, and the 6-section Allen grid 1024 × 1000 so two rows of three cards fit. Each capture is preceded by a fresh page load and a wait until Shiny is idle and the page shows the expected count; focus rings are removed and the page is scrolled to the top. For the RGB view, whose gene menus take room from the plot, the viewport is made taller by exactly what the plot lost, so it has the size and extent of the feature plot and Figure 4b,c share one crop. Each `results/captures/<name>.json` records the viewport, the page text, every visible text box with its font size, and the plot canvases' positions. The Builder script waits for the Shiny session before it clicks (a click on the first-paint button is otherwise lost).

The counts below are those of `results/checks.json`, written by `scripts/prepare_inputs.R` before the captures; the capture scripts read them from there.

| Capture | Data set | Steps | Wait for | Used in |
|---|---|---|---|---|
| `ren-projection` | Ren et al. COVID-19 atlas | Projection page; Projection `tsne`; Colour by `major_type` | `view with <ren.cells> points` | Fig. 1a |
| `ren-linked-local` | Ren | Linked views; colour by `major_type`; Share → Open JSON `results/selections/ren-linked-local.json` | `<ren.selected>` selected, `TCR <ren.selected_tcr>` | Fig. 3 status row |
| `xenium-cluster` | Mouse brain (Xenium) | Spatial page; FOV `fov`; Plot type ImageDimPlot; Colour by `cluster` | idle | Fig. 4a |
| `xenium-feature` | Xenium | Plot type ImageFeaturePlot; Feature `Slc17a7` | idle | Fig. 4b and its colour bar |
| `xenium-rgb` | Xenium | Plot type Co-expression (RGB); R `Slc17a7`, G `Gad1`, B `Gad2` | idle, plot as large as in the feature view | Fig. 4c |
| `xenium-linked-selected` | Xenium | Linked views; Open JSON `xenium-linked-selected.json` | `<xenium.selected>` selected | identity check for Fig. 4d,e |
| `hla-10` | HLA & TCR | Linked views; colour by `sample`; Open JSON `hla-10.json` | `<hla.strict>` selected | Fig. 5 status row |
| `hla-293` | HLA & TCR | Linked views; colour by `sample`; Open JSON `hla-293.json` | `<hla.gene>` selected | Fig. 7 status row |
| `hla-motif` | HLA & TCR | HLA & TCR Motifs; Chain TRB; Network scope All cells; Colour by Motif cluster | `view with N points` | Fig. 6a |
| `hla-associations` | HLA & TCR | same page, HLA Associations tab (opens on one allele and one motif component) | a donor table row | Fig. 6b values |
| `e18-projection` | 10x E18 mouse brain (1.3M) | Projection page; Projection `umap`; Colour by `seurat_clusters` | `view with <e18.cells> points` | Supp. Fig. S2 |
| `allen-grid-6` | Allen whole mouse brain MERFISH (59 sections, 3.9M) | Spatial page; "Show all" panels; 6 sections spread evenly along the series (Sections list positions 2 … n−2); Columns 3; Colour by `neurotransmitter`; Panel shape Square | `6 of 59` | Supp. Fig. S3 |
| `builder-configure` | Builder | Load example datasets (three built-in examples); Configure page of "Complete Viewer demo" | 180 cells, 164 genes | Fig. 2a |
| `builder-review` | Builder | Finish Checking for each dataset (no setting changed); Continue to Review | All datasets checked | Fig. 2b |

Linked views loads per-cell codes only for the active colouring and refuses a saved view whose colouring has none yet, so the script colours by the saved view's colouring before opening it. The Builder keeps its project in the server session, so `run.sh` starts a fresh Builder for every capture run.

### Saved selections

A saved Linked views file names its data set by cell count and cell fingerprint and lists cell identifiers, so a file made for a larger data set is refused. The example CRBs of the measured revision are smaller than those of the revision the figures were first made from (HLA & TCR 12,000 → 2,000 cells, Xenium 5,000 → 2,000; only 2 of the 10, 55 of the 293 and 197 of the 500 selected cells still exist), so `prepare_inputs.R` makes the selections again, by rules on the data. The rules selected exactly 10, 293 and 500 cells on the earlier example CRBs:

- `hla-10` (Fig. 5): cells whose TRB has the genes TRBV19.None.TRBJ1-5.TRBC1 and the CDR3 CASSIYSNQPQHF (one exact TRB, found in donor 1 and donor 2);
- `hla-293` (Fig. 7): cells whose CTgene is TRAV27.TRAJ42.TRAC_TRBV19.None.TRBJ2-7.TRBC2 (the gene-defined clone), with its box in the stack layout computed from the clone order;
- `xenium-linked-selected` (Fig. 4d,e): cells with UMAP 1 in [−4.165, 0.447] and UMAP 2 ≥ 6.67, with the box in the Viewer's normalised UMAP coordinates;
- `ren-linked-local` (Fig. 3) is a file exported from the Viewer and kept; the script checks that it matches the Ren data (cell count, fingerprint, every identifier).

## Figures

Every count a figure quotes is computed into `results/checks.json` by `scripts/prepare_inputs.R` and compared with the captured pages; what changed between revisions of the demo data is in Git history (`archive/README-8.3.0-run.md`, branch `backup/pre-refactor-20261129`).

`scripts/figures.R` draws every figure at its printed size with ggplot2 and patchwork:

- width 170 mm (double column), height at most 225 mm; PDF through `cairo_pdf` with Arial embedded and text kept as text, plus a 300 dpi PNG preview;
- panel labels 8 pt bold upright, all other text 7 pt; lines at least 0.25 pt (0.5 pt by default);
- legends inside the figure; no figure titles or captions in the files (they are in the manuscript);
- drawn panels use colour-blind-safe Okabe–Ito colours; point clouds are rasterised at 300 dpi inside the vector PDF;
- screenshot panels are rectangular crops of the native 3× captures, placed without resampling at a scale where the smallest interface text inside the crop prints at 6 pt or more (the Fig. 5 status strip is 96 mm wide for that reason; the Fig. 4 tissue crops end before the plot toolbar). Crops are derived from the capture records (page-content area, plot canvas, dark tissue image, Linked views status row, Builder Review list), not typed coordinates.

Redrawn panels (Fig. 3a–d, 4d–e, 5, 7, S1) use the original coordinates and identifiers from the data set the Viewer shows: `scripts/prepare_inputs.R` reads them with `readCerebro()` of the installed package from the Ren CRB (and its immune sidecar) and from the HLA & TCR and Xenium example CRBs of the installed package. The clone bands are the R translation of the Viewer's Expansion bands layout (one band per clone-size tier that the data set has, CTgene clones, the Viewer's deterministic jitter); the TRB sharing classes are the Viewer's Clone sharing rule (V;J;CDR3 clonotype, unit = sample, group = major type). The script stops only if the data contradict themselves; every count it computes is written to `results/checks.json`, and `figures.R` stops if a captured page shows a different count.

| Count | Now | Before |
|---|---|---|
| Ren cells / TCR-bearing cells / TCR and BCR records | 1,462,702 / 220,968 / 503,432 | same |
| Ren selection / with TCR / without TCR | 13,556 / 6,569 / 6,987 | same |
| Ren TRB sharing: private / within group / across groups | 157,507 / 1,462 / 553 | same (labels "major type" → "group") |
| HLA & TCR cells | 2,000 | 12,000 |
| HLA & TCR exact-TRB selection (donor 1 / donor 2) | 2 (1 / 1) | 10 (2 / 8) |
| HLA & TCR gene-defined selection (donor 1 / donor 2) | 55 (32 / 23) | 293 (142 / 151) |
| Distinct TRB CDR3 in it; largest | 5; 41 | 10; 227 |
| Xenium cells / selection / clusters | 2,000 / 197 / 24 | 5,000 / 500 / 24 |
| E18 cells | 1,306,127 | 1,306,127 |
| Allen cells / sections | 3,938,808 / 59 | new (Supp. Fig. S3) |

## Checks

`../_shared/check_figures.R` reads each PDF (page size, embedded fonts, file size), its SVG twin in `figures/qa/` (every font size and stroke width) and `figures/qa/screenshot-qa.csv` (per crop: printed width, effective ppi, smallest interface text in pt, any text below 6 pt, any text the crop cuts), writes `figures/qa/figure-check.csv` and fails on any breach. It also reads every screenshot's placed resolution back from the PDF (`pdfimages -list`, so poppler must provide `pdfimages` too) and fails if it differs from the ppi in `screenshot-qa.csv` by more than 1% or if the crop's smallest text would then print under 6 pt (`figures/qa/screenshot-placement.csv`). `figures.R` therefore gives every screenshot panel an absolute width and height in the patchwork layout: with relative widths or heights patchwork rescales a crop to the space left over, and the Figure 7 status row once printed at 489 ppi (smallest text 4.9 pt) while the QA record said 376 ppi (6.3 pt). `cairo_pdf` rounds the page to whole points, so 170 mm is reported as 169.7 mm.

## Limits

- Interface text inside screenshots is raster, not editable text; it is sized, not converted.
- The Viewer's navigation mini-map is part of the plot canvas and is kept in the projection screenshots.
- The RGB co-expression view draws no tissue image; its crop uses the same plot extent as the feature plot (the page is made taller so the plot is as large).
- The motif-network canvas of the Viewer clips nodes at its top edge in the capture; the crop shows the Viewer as it draws.
- The 2026-11-13 validation run used WSL's headless Chrome without a GPU. Captures other than the Xenium ones were taken before `capture_lib.R` recorded the plot-toolbar buttons (`overlays` in the JSON); only Figure 4 uses them, and a full `run.sh all` records them everywhere.
- The Fig. 2 Review crop ends under the last dataset card: the Review page of this revision keeps its Output section behind a fixed footer bar at the 1024 × 720 viewport.
- The Supp. Fig. S3 capture has no GPU: the Viewer then draws two section panels until "Show all" is pressed, which the capture script does. The hidden accessibility text of the cards ("<section> view with N points") is recorded as cut text in `screenshot-qa.csv` but is not drawn. The white disc and other white patches in some sections (e.g. in Section 29) are gaps in the Allen data, not a drawing fault. Six of the 59 sections are shown, chosen by position, not by content.
