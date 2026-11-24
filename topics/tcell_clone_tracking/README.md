# T-cell clone tracking in the pan-cancer T-cell atlas

- **Version**: pin
- **Platform**: Linux (WSL)
- **Run**: `bash topics/tcell_clone_tracking/run.sh help`
- **Results**: `results/` (a new run writes here; earlier ones, which the text below may describe, are in `archive/`)
- **Figures**: `figures/`

A case for the manuscript: in the pan-cancer T-cell atlas of Zheng et al. (2021, Science 374:abe6474), follow the cells of one TCR clone of one patient in the tumour (T), the adjacent normal tissue (N) and the blood (P), and see where on the published CD8 differentiation/exhaustion pseudotime they sit. The other Viewer cases link the *same cell* (one barcode) across views; here the linked unit is a *clone lineage* (different cells that share one TCR). Nothing here is a new biological finding: the paper already analysed clone sharing across tissues. The case shows that CerebroNexus can reproduce and inspect that kind of statement for one clone of one patient, and reports how many of the clone's cells each view can show.

The results of the recorded run on 7.0.0 (clone composition, pseudotime, Viewer verification and timings, comparison with Zheng et al.) are in [`archive/README-7.0.0-run.md`](archive/README-7.0.0-run.md); a new run writes its tables to `results/`.

## Run

`run.sh redraw` draws and checks the figure from what is committed under `results/` (the tables, `results/captures/` and `results/inputs/tcell.rds`, the per-cell plot input): it needs neither the data set nor CerebroNexus. `run.sh figures` makes `tcell.rds` again from the CRB and refuses a file over 90 MB; `targets::tar_make()` redraws the figure from the same files.

```bash
TCELL_PREPARED=<large-demo cache with tcell/> bash topics/tcell_clone_tracking/run.sh          # install, link, select, capture, figures
bash topics/tcell_clone_tracking/run.sh build                                                   # instead of link: build the data set from Zenodo
Rscript -e 'testthat::test_dir("topics/tcell_clone_tracking/tests")'
```

`run.sh` (Linux or WSL) takes a source snapshot of the locked commit, installs it into its own library, hard-links the prepared data set into `$TCELL_WORK/cache` (default `~/.cache/cerebronexus-tcell`), chooses the clones (`select`), starts the Viewer of the locked commit with `run-demo.R --tcell-only --no-browser` and drives it in headless Chromium (`capture`), then reads the CRB, checks it against the selection and draws the figure (`figures`; needs Arial, found as in `topics/expression_backends`, and poppler for the rule check, taken from `nix-shell -p poppler-utils R` when it is not installed). 

| Step | Script | Writes |
|---|---|---|
| select | `scripts/select_clones.R` | `results/selected_clones.csv`, `reference_barcodes_<clone>.txt`, `composition_<clone>.csv`, `pseudotime_<clone>.csv`, `sharing_summary.csv`, `patient_clones.csv`, `source-files.tsv` |
| capture | `scripts/capture_viewer.R` | `results/captures/*.png|json`, `results/linked-view-<clone>.json`, `exported_barcodes_<clone>.txt`, `verification.csv`, `viewer_timings.csv`, `viewer_pages.json` |
| figures | `scripts/prepare_inputs.R`, `scripts/figures.R` | `results/crb_checks.csv`, `figures/fig-tcell-clone-tracking.{pdf,png}`, `figures/qa/` |

`<clone>` is `primary` or `control`. `results/run.log` is the console output of the recorded run with `sessionInfo()` and the exit status.

## Software

- CerebroNexus: the revision in `../cerebronexus.pin` (this topic keeps no copy of it). `run.sh` installs it with `R CMD INSTALL` into a separate library (`$TCELL_WORK/lib-<commit>`), which comes first in `R_LIBS` for every step, and runs the Viewer from a source snapshot of the same commit (`run-demo.R` loads its own checkout). The earlier results in `archive/` were made with 7.0.0 (commit `0a4c126`, branch `builder/04_slim-project`) and are not rerun yet; the sections below describe that run.
- The task was first written for tag `v6.0.0` (then commit `33150d9d7`, branch `builder/03_builder`). That branch has since been rewritten and the tag now names another commit (`d5ad68c32`); the topic was moved to the 7.0.0 tip, which the authors treat as the final Viewer.
- R 4.6.1 on WSL2 (Ubuntu); headless Chrome 153 through `chromote` (WebGL2 on SwiftShader, no WebGPU: software rendering, so the timings below are not GPU timings). Package versions are in `results/run.log`.

## Inputs

Zenodo record 5461803, version v20210906 (<https://doi.org/10.5281/zenodo.5461803>), CC BY 4.0. Source, licence and every change the build makes are in `data-raw/large-demo/tcell.ATTRIBUTION.md` of CerebroNexus. Sizes and MD5 measured on the files used (`results/source-files.tsv`); they equal the values the build script expects.

| File | URL | Bytes | MD5 |
|---|---|---|---|
| `data.expression.tar.gz` | https://zenodo.org/api/records/5461803/files/data.expression.tar.gz/content | 14,004,090,334 | `e4abd31e6a8dfe8b9b33b6f22b264b3f` |
| `data.metaInfo.tar.gz` | https://zenodo.org/api/records/5461803/files/data.metaInfo.tar.gz/content | 60,547,827 | `be18bdf0f2a6ac7cd54d8d7ce64dc2a8` |
| `data.tcr.tar.gz` | https://zenodo.org/api/records/5461803/files/data.tcr.tar.gz/content | 16,783,417 | `63b1633d6d7558ef0ec04503f9a39060` |

`select_clones.R` reads only `metaInfo/panC.freq.all.meta.tb.rds`, `metaInfo/CD8_Tex.dpt_pseudotime.txt.gz` and `tcr/byCell/tcr.zhangLab.comb.flt.rds`, unpacked by `run.sh`. The download, the CRB, the H5 file and the repertoire file stay in the cache; none is committed.

## Data limits

Every statement made from this topic keeps to these limits:

- TCR data cover only 86 patients (168,901 cells); per cell only the first α and the first β chain are used (the second only when the first is missing).
- A repertoire sample is a patient × tissue site (T, N, P, L).
- V/J genes (`CTgene`) exist only for the 20,176 Smart-seq2 TCR cells of 33 patients (see the problems under Results); views that call clones by gene cover only those cells.
- The pseudotime is the authors' published CD8 diffusion pseudotime. It belongs to **mini-clusters**, not to single cells: every CD8 cell of a mini-cluster has the same value. The Viewer's `pseudotime` is its rank scaled to (0, 1]; the published value is the cell-table column `cd8_dpt`.
- The UMAP (`harmony_umap`) was computed by the build script, not taken from the paper; distances on it are not interpreted.
- 10x and Smart-seq2 expression values are on different scales; no expression is compared across technologies (this topic compares no expression at all).

## Selection rules

Fixed in `scripts/select_clones.R` (constants at the top) before the Viewer was opened, computed from the raw tables only, with clones, samples and pseudotime defined exactly as the build script defines them (re-implemented, not read from the Viewer). The rules were not changed after seeing the result.

- **Cells**: CD8 cells (`stype == "CD8"`) of the TCR table that map to a unique cell of the cell table.
- **Clone**: exact CTaa (CDR3 α / CDR3 β amino-acid pair), as in the Viewer.
- **Patient**: has TCR-bearing CD8 cells in all of T, N and P.
- **Primary clone**: a clone with the patient's largest T count (ties included) that has at least `k = 5` cells in P. Among patients: the largest T count, then the patient identifier alphabetically; a remaining tie within a patient goes to the alphabetically first CTaa (this last tie rule was added to make the rule total; it was not needed).
- **Control clone**: same patient, at least 10 cells in T and none in N or P; the largest T count, then the alphabetically first CTaa.
- If no clone meets a rule the script stops; it never relaxes a rule.

The tests in `tests/test-select-clones.R` cover ties (between patients and within one), the inclusive `k` threshold, the case where the top T clone lacks blood cells (no clone chosen), patients missing a site, the control rule, chain choice and CD8-only counting.

## Figure

`figures/fig-tcell-clone-tracking.{pdf,png}` (170 mm wide), drawn by `scripts/figures.R` in the style of Figures 5 and 7 of `topics/interface_figures`: the Linked views status row is an unmodified crop of the Viewer capture; every scatter is redrawn from the CRB coordinates.

- **a** all 397,810 cells on `harmony_umap`, coloured by the cell state named in the meta-cluster (Tn, Tm, Tem, Temra, Trm, Tex, Tk/MAIT, ISG, Treg, Tfh/Th17, Mix). 41 meta-clusters cannot be told apart by colour, so their states are coloured (Paul Tol's colour-blind-safe muted set plus black and grey); this departs from "coloured by meta-cluster". The sites in c–e use Okabe–Ito orange, green and blue.
- **b** the patient's CD8 clones by the sites they are seen at.
- **c** the primary clone's 34 cells by site over the grey atlas; below it the Viewer's status row for the same 34 cells.
- **d** rank-scaled pseudotime of each primary-clone cell by site, shaped by meta-cluster; grey lines and labels are the medians of the meta-clusters of the continuum; the cells off the continuum are listed.
- **e** cells per site of the primary and the control clone; the control has 0 in N and P.

Rules checked (`figures/qa/`): 170 mm wide (cairo rounds to 169.7 mm), 155.6 mm high; vector PDF with Arial and Arial Bold embedded and text kept as text, 0.24 MB; text 7 pt, panel labels 8 pt bold, nothing under 7 pt in the drawn panels; thinnest line 0.38 pt; the only rasters are the two point clouds at 300 ppi and the unmodified status-row screenshot at 362 ppi, all RGB (`pdfimages.txt`), the screenshot placed at an absolute 150 mm width so its smallest interface text prints at 6.6 pt (`screenshot-qa.csv`). The screenshot's text is part of the image and not editable. `figure-check.csv` is written by `topics/_shared/check_figures.R`; the SVG twin is rebuilt by `run.sh` and not committed.

## What cannot be concluded

- Nothing about antigen specificity, tumour reactivity or HLA restriction of either clone; the TCR sequences alone do not show it.
- No developmental path or direction: the pseudotime is a published mini-cluster summary, and cells of one clone at different pseudotimes do not show that one state gave rise to another.
- No generalisation beyond one clone of one patient: the rules picked one example; other patients or rules could give other pictures, and 34 and 10 cells are small numbers.
- No statement from UMAP distances (computed here, not the paper's embedding), and no expression comparison across 10x and Smart-seq2 data.
- "Not seen in N or P" for the control clone means no sampled cell, not absence from the tissue: only a sample of the patient's T cells was sequenced at each site.
