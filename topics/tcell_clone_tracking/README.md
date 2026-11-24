# T-cell clone tracking in the pan-cancer T-cell atlas

- **Version**: pin
- **Platform**: Linux (WSL)
- **Run**: `bash topics/tcell_clone_tracking/run.sh help`
- **Results**: `results/` (a new run writes here; earlier ones, which the text below may describe, are in `archive/`)
- **Figures**: `figures/`

A case for the manuscript: in the pan-cancer T-cell atlas of Zheng et al. (2021, Science 374:abe6474), follow the cells of one TCR clone of one patient in the tumour (T), the adjacent normal tissue (N) and the blood (P), and see where on the published CD8 differentiation/exhaustion pseudotime they sit. The other Viewer cases link the *same cell* (one barcode) across views; here the linked unit is a *clone lineage* (different cells that share one TCR). Nothing here is a new biological finding: the paper already analysed clone sharing across tissues. The case shows that CerebroNexus can reproduce and inspect that kind of statement for one clone of one patient, and reports how many of the clone's cells each view can show.

## Run

```bash
TCELL_PREPARED=<large-demo cache with tcell/> bash topics/tcell_clone_tracking/run.sh          # install, link, select, capture, figures
bash topics/tcell_clone_tracking/run.sh build                                                   # instead of link: build the data set from Zenodo
Rscript -e 'testthat::test_dir("topics/tcell_clone_tracking/tests")'
```

`run.sh` (Linux or WSL) takes a source snapshot of the locked commit, installs it into its own library, hard-links the prepared data set into `$TCELL_WORK/cache` (default `~/.cache/cerebronexus-tcell`), chooses the clones (`select`), starts the Viewer of the locked commit with `run-demo.R --tcell-only --no-browser` and drives it in headless Chromium (`capture`), then reads the CRB, checks it against the selection and draws the figure (`figures`; needs Arial, found as in `topics/expression_backends`, and poppler for the rule check, taken from `nix-shell -p poppler-utils R` when it is not installed). The figure can also be redrawn through `targets` when `TCELL_INPUTS` names the folder with `tcell.rds` (written by `prepare_inputs.R`); without it `targets.R` adds no targets, because the per-cell plot input (397,810 cells) is not committed.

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

### The data set was not rebuilt

The recorded run did **not** rebuild the T-cell data set with `run-demo.R --data=tcell --prepare-only`. It uses the data set already prepared in the user's large-demo cache on 2026-10-23 (`cerebro-v1`; identical copies in WSL `~/.cache/R/CerebroNexus/large-examples/tcell` and `C:\Users\wangx\Projects\data\large-examples\tcell`, same MD5 for the CRB and the repertoire file). That build ran `prepare_viewer_tcell_data.R` at commit `292b93074` (2026-10-23 19:48, CRB written 19:52). Between that commit and the locked commit the script changed only in formatting (`air`) and in one guard (`na.rm = TRUE` when counting cores); its data-set version stamp is still 1, so the locked commit accepts the prepared files as current. The package code that wrote the CRB (`saveCerebro`, the H5 writer) is the one of that day. `prepare_inputs.R` reads the CRB with the locked commit and checks it cell by cell against the published tables (`results/crb_checks.csv`, all checks pass); the Viewer of the locked commit writes its own Viewer pack (`*.viewer/`) on first start. The `build` step of `run.sh` runs the build of the locked commit; it was not run here.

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

## Results

26 patients have CD8 TCR data at T, N and P. The rules choose patient **CRC.LeiZhang2018.CRC.P0215** (colorectal cancer, Smart-seq2 data of the authors' laboratory):

| Clone | CTaa | T | N | P | L | CD8 cells |
|---|---|---|---|---|---|---|
| primary | `CAASVGETGANNLFF_CASSKTGDTQYF` | 24 | 2 | 8 | 0 | 34 |
| control | `CIVRVERGGTYKYIF_CASSLPGTGVYEQYF` | 10 | 0 | 0 | 0 | 10 |

No CD4 cell of the patient carries either CTaa. The patient's 98 CD8 clones: 78 seen at one site (22 T, 22 N, 34 P), 20 at two or more (12 T+N, 6 T+P, 2 T+N+P, 0 N+P); counting all lineages, 354 private and 24 shared (`results/sharing_summary.csv`).

**Meta-clusters** (`results/composition_primary.csv`): the primary clone's T cells are mostly Tem.GZMK (11) and Trm.ZNF683 (4), with Tn.MAL (2), Tm.IL7R (3), Tem.CXCR5 (2), Tex.TCF7 (1) and ISG.IFIT1 (1); its N cells are Tem.CXCR5 and Tem.GZMK (1 each); its P cells are Tem.GZMK (3), Tem.CXCR5 (2), Trm.ZNF683 (2) and Temra.CX3CR1 (1). None is in Tex.CXCL13 or Tex.PDCD1. The control clone's 10 T cells are Tem.GZMK (4), Trm.ZNF683 (2), Tex.CXCL13 (2), ISG.IFIT1 (1) and MAIT.SLC4A10 (1).

**Pseudotime** (rank-scaled; `results/pseudotime_primary.csv`): 31 of the 34 primary cells lie on the CD8 continuum (the Temra, Tex.TCF7 and ISG cells are outside it). Against the spread of all 159,858 continuum cells per meta-cluster (figure panel d; median and quartiles: Tn.MAL 0.05 [0.03, 0.08], Tm.IL7R 0.25 [0.17, 0.37], Tem.CXCR5 0.39 [0.26, 0.50], Tem.GZMK 0.66 [0.59, 0.71], Trm.ZNF683 0.68 [0.51, 0.79], Tex.PDCD1 0.79 [0.72, 0.86], Tex.CXCL13 0.92 [0.84, 0.96]): the 7 P cells on the continuum lie between 0.57 and 0.86 and the 2 N cells at 0.34 and 0.87, i.e. within the ranges of the Tem and Trm meta-clusters (they are Tem.CXCR5, Tem.GZMK and Trm.ZNF683 cells) and below the Tex.CXCL13 median, the highest three overlapping its lower quartile; the 22 T cells span almost the whole axis (0.06 to 0.91, median 0.66), from the Tn.MAL range to the two Trm.ZNF683 cells at 0.90 and 0.91, which lie near the Tex.CXCL13 median. 8 of the 10 control cells are on the continuum (0.74 to 0.92), including the two Tex.CXCL13 cells at 0.87. Because the value belongs to mini-clusters, cells of one mini-cluster share a value (for example three T cells at 0.737).

**Viewer verification** (`results/verification.csv`): opening each reference set in Linked views (Share > Open JSON) and exporting it again (Share > Download JSON) returns the same cells: 0 missing, 0 extra, 0 duplicated, for both clones. The status row and the composition panel agree with the selection: 34 selected, T 24 / P 8 / N 2 (control: 10, all T); coverage chips HARMONY_UMAP 34, Trajectory 31, TCR 34 (control: 10 / 8 / 10). The trajectory shows only cells on the CD8 continuum, which accounts for the missing 3 and 2 cells. `prepare_inputs.R` confirms per cell that the CRB holds the same site, meta-cluster, `cd8_dpt`, trajectory pseudotime and CTaa (`results/crb_checks.csv`), and recomputes the Clone Sharing counts from the repertoire file.

**Viewer at 397,810 cells** (`results/viewer_timings.csv`, the recorded 7.0.0 run; headless Chrome with software WebGL on SwiftShader, one repetition, so these are rough): opening the data set 1.2–4.7 s after the page; first open of Linked views with three panels 3.8 s; recolouring by `tissue_site` 1.4 s; opening a 10- or 34-cell reference set 2.7–2.9 s to the "Restored" message and 3.0–3.1 s to the updated status row and the next drawn frame. Clone Sharing (TRB, unit `tissue_site`, grouped by `patient`) 12 s; Compare for the patient's three samples 15 s; Trajectory page 2.3 s, a saved selection on it 1.5 s. Trial runs of the same script on the same host (v6.0.0 and 7.0.0) gave 1.1–4.6 s for the same Linked views steps and 6–16 s for Clone Sharing and Compare, so single numbers vary by a factor of 2–3. No uncaught JavaScript error, console error or Shiny output error was recorded on any page.

Problems found (recorded, not fixed; CerebroNexus was not changed):

1. **The data set has no V/J genes (`CTgene`) for its 10x cells.** The build script takes the V and J gene from the authors' identifier as the first and last `_`-separated field. The Smart-seq2 identifiers have that form (`TRAV26-1_AGAGC(TT)CAGGA_TRAJ45`); the 10x identifiers do not (`TRAV38-2DV8|None|TRAJ42|TRAC|TGTG…`), so `CTgene` is empty for all 148,725 10x cells, of 53 of the 86 patients, and only the 20,176 Smart-seq2 cells of 33 patients have it. `CTaa` and `CTnt` are complete. Everything in the Viewer that calls clones by gene therefore sees only those 20,176 cells: the Linked views clone panel (its default clone call is `gene`; header "20,176 receptor-bearing cells, 13,947 clonotypes"), Clone Sharing (V;J;CDR3) and the gene-called Clonal projection. The tracked patient is a Smart-seq2 patient (518 of 518 TCR cells have `CTgene`), so its clones are complete in every view used here; the selection itself uses `CTaa` and is not affected. Found while checking the 7.0.0 run; the data set was not changed.
2. **Clone Sharing cannot be limited to one patient.** The page has no sample filter (its group filters apply only to the Clonal projection tab), its clonotype is V;J;CDR3 of one chain (TRB for "All chains"), not the CTaa pair, and the "Private" bar keeps the label "Private (1 sample)" when the unit is `tissue_site`. With unit `tissue_site` and grouping by `patient` it shows, for the 20,176 cells with V/J genes (item 1), 13,577 private, 649 shared within one patient and 21 shared across patients; `prepare_inputs.R` recomputes these counts from the repertoire file. The patient-level view is therefore the Compare tab (samples `P0215 (T)`, `(N)`, `(P)`, clone call `aa`, top 10 clones per sample, `results/captures/tcell-compare.png`): of the 27 clones it lists the primary clone is first and the control clone fourth. Compare by itself also inherits the grouping chosen on Clone Sharing (both use `ir_groupBy`), so the script resets it to None first; panel b of the figure is redrawn from `sharing_summary.csv`.
3. **A 34-cell selection is hard to see among 397,810 cells.** In the three linked panels the selected cells are drawn at the same size as all others, so even after Focus they are single pixels at a 1440 px wide page (`results/captures/tcell-linked-primary-focus.png`); the figure therefore redraws the clone's cells enlarged from the coordinates.
4. **Linked views keeps an empty output marked "recalculating".** In 7.0.0 the selected-cells panel (`coordviews_selected_cells_UI`) stays in Shiny's recalculating state while empty, so a page never looks idle; the capture script ignores that one output when it waits.
5. At a 1024 px wide page (the size `topics/interface_figures` uses) the Linked views status row wraps and cuts the TCR chip, so these captures use 1440 × 900.

Fixed in 7.0.0: with v6.0.0 (commit `33150d9d7`), opening a saved selection on a freshly opened Trajectory page reported "Restored 34 selected cells" but selected none until the user had dragged on the plot once. With 7.0.0 the first open selects the 31 cells on the continuum; the capture script still checks the fresh page first (`verification.csv`, "trajectory page, fresh"). In both versions the 3 cells off the continuum are dropped without a note while the message says 34.

## Figure

`figures/fig-tcell-clone-tracking.{pdf,png}` (170 mm wide), drawn by `scripts/figures.R` in the style of Figures 5 and 7 of `topics/interface_figures`: the Linked views status row is an unmodified crop of the Viewer capture; every scatter is redrawn from the CRB coordinates.

- **a** all 397,810 cells on `harmony_umap`, coloured by the cell state named in the meta-cluster (Tn, Tm, Tem, Temra, Trm, Tex, Tk/MAIT, ISG, Treg, Tfh/Th17, Mix). 41 meta-clusters cannot be told apart by colour, so their states are coloured (Paul Tol's colour-blind-safe muted set plus black and grey); this departs from "coloured by meta-cluster". The sites in c–e use Okabe–Ito orange, green and blue.
- **b** the patient's CD8 clones by the sites they are seen at.
- **c** the primary clone's 34 cells by site over the grey atlas; below it the Viewer's status row for the same 34 cells.
- **d** rank-scaled pseudotime of each primary-clone cell by site, shaped by meta-cluster; grey lines and labels are the medians of the meta-clusters of the continuum; the cells off the continuum are listed.
- **e** cells per site of the primary and the control clone; the control has 0 in N and P.

Rules checked (`figures/qa/`): 170 mm wide (cairo rounds to 169.7 mm), 155.6 mm high; vector PDF with Arial and Arial Bold embedded and text kept as text, 0.24 MB; text 7 pt, panel labels 8 pt bold, nothing under 7 pt in the drawn panels; thinnest line 0.38 pt; the only rasters are the two point clouds at 300 ppi and the unmodified status-row screenshot at 362 ppi, all RGB (`pdfimages.txt`), the screenshot placed at an absolute 150 mm width so its smallest interface text prints at 6.6 pt (`screenshot-qa.csv`). The screenshot's text is part of the image and not editable. `figure-check.csv` is written by `topics/interface_figures/scripts/check_figures.R`; the SVG twin is rebuilt by `run.sh` and not committed.

## Comparison with Zheng et al.

Qualitatively, the primary clone fits what the paper reports at the level of meta-clusters: clones shared between tumour and blood are found in effector-memory and effector (Tem, Temra) states and in tissue-resident memory cells, whereas the CXCL13+ exhausted cells are mostly confined to the tumour. Here the T+N+P clone has no Tex.CXCL13 cell and its blood cells are Tem/Temra/Trm, while the tumour-only control clone includes two Tex.CXCL13 cells. Where it does not simply match: the primary clone also has single T cells in the naive (Tn.MAL) and early memory states and one Tex.TCF7 cell, and the paper's conclusions rest on cohort-level statistics (STARTRAC indices over many patients), not on one clone. This comparison was made against the paper's stated conclusions, not by re-running its analyses.

## What cannot be concluded

- Nothing about antigen specificity, tumour reactivity or HLA restriction of either clone; the TCR sequences alone do not show it.
- No developmental path or direction: the pseudotime is a published mini-cluster summary, and cells of one clone at different pseudotimes do not show that one state gave rise to another.
- No generalisation beyond one clone of one patient: the rules picked one example; other patients or rules could give other pictures, and 34 and 10 cells are small numbers.
- No statement from UMAP distances (computed here, not the paper's embedding), and no expression comparison across 10x and Smart-seq2 data.
- "Not seen in N or P" for the control clone means no sampled cell, not absence from the tissue: only a sample of the patient's T cells was sequenced at each site.
