# Builder validation on real data

- **Version**: `--ref`
- **Platform**: Windows (Git Bash) or Linux
- **Run**: `bash topics/builder_validation/run.sh help`
- **Results**: `results/<run>/` (a new run writes a new folder; earlier runs are in Git history)
- **Figures**: `figures/`

Six experiments test the CerebroNexus Builder headlessly, through the functions its tests and its Shiny server call, on real inputs (Visium, Xenium, PBMC, a cellxgene h5ad):

| | Experiment | Result file |
|---|---|---|
| A | malformed inputs: where the Builder stops, with what message | `A_malformed_inputs.csv` |
| B | end to end on real inputs, including the exported Viewer App | `B_end_to_end.csv` |
| C | publication faults and recovery (kills, full disk, locked files) | `C_publish_faults.csv` |
| D | spatial background-image transforms, rendered in the Viewer and measured | `D_spatial_transforms.csv` |
| E | authorization boundary and data leakage of the exported App (`THREAT_MODEL.md`) | `E_security.csv` |
| F | cell selection, cross-view mapping and sidecars | `F_*.csv` |

Every run writes to its own folder `results/<YYYYMMDD-HHMMSS>_<version>_<sha7>/` with plain file names; nothing in the scripts names a commit or a version, and `scripts/common.R` stops a run (`assert_cerebronexus()`) when the loaded CerebroNexus is not the commit `--ref` resolved to. The findings and tables of the earlier runs (6.0.0 and the fixes up to 8.3.0) are in Git history (branch `backup/pre-refactor-20261129`, `archive/README-2026-10-27-to-8.3.0.md`).

## How the Builder is driven

`scripts/common.R` sources the Builder runtime from the installed package in the order of the top-level `source()` calls of `inst/builder/app.R` (read from that file at run time; without UI, Shiny server programs, worker and session files; the HLA core comes from the package namespace), so a helper file that moves or goes away does not break the scripts and runs the route of `tests/testthat/test-builder-end-to-end.R`:

| Stage | Functions |
|---|---|
| profile | `builder_seurat_file_adapter()`, `builder_adapter_inspect()` |
| plan | `builder_recommend_metadata()`, `builder_default_settings()`, Review policy as `builder_e2e_review_metadata_policy()` in the test helper, `builder_snapshot_seurat()`, `builder_freeze_plan()` |
| build | `builder_coordinator_prepare()`, `builder_execute_plan()` |
| publish | `builder_coordinator_publish()`; in C via `builder_coordinator_settle()`, the function the server calls (`server/imports.R`) |

All builds use the embedded expression backend and output "CRB files + Viewer App". Spatial images are attached as external image records built with `builder_alignment_record()`, as the Spatial page stores them. The Viewer is started with `shiny::runApp()` in a separate R process whose library has every package except CerebroNexus (the exported App must be self-contained, as in `privacy_start_app()` of the tests), and is driven with shinytest2/chromote (headless Chrome).

## Inputs (`scripts/00_prepare_inputs.R`, checksums in `results/inputs.csv`)

| Input | Source | Size |
|---|---|---|
| `visium_anterior1.rds` + `visium_anterior1_he.png` | SeuratData `stxBrain` anterior1 (10x Visium), all spots and genes, light processing as `data-raw/build_spatial_demos.R`; lowres H&E 600 x 599 px | 2,696 spots x 31,053 genes |
| `xenium_brain.rds` + `xenium_dapi.png` | 10x Xenium mouse brain CTX+HP outs bundle (`cf.10xgenomics.com/.../Xenium_V1_FF_Mouse_Brain_Coronal_Subset_CTX_HP_outs.zip`), matrix read with rhdf5, centroids FOV in microns; DAPI MIP via RBioFormats, 1602 x 1040 px | 36,602 cells x 248 genes |
| `pbmc_seurat.rds`, `pbmc_SCE.rds` | `inst/extdata/examples` of the package | 80 cells x 230 genes |
| `pbmc3k.h5ad` | cellxgene example dataset (`chanzuckerberg/cellxgene/main/example-dataset/pbmc3k.h5ad`, legacy AnnData layout) | 2,638 cells x 1,838 genes |

## Running

`bash topics/builder_validation/run.sh <step>` (from the repository root):

1. **Work folders**: `env/` (CerebroNexus source and library) and `data/` (inputs, builds, releases) are git-ignored; create them as plain directories or as symlinks to a larger disk. The Builder refuses symbolic links in source and output paths.
2. **Inputs**: download `pbmc3k.h5ad` to `data/raw/` and unzip the Xenium outs bundle to `data/raw/xenium/brain/` (only `cell_feature_matrix.h5`, `cells.csv.gz`, `experiment.xenium` and `morphology_mip.ome.tif` are used, 222 MB; they can be read out of the remote zip with range requests). `stxBrain.SeuratData` and EBImage are needed too. Then `run.sh prepare`.
3. **Run**: `run.sh run --ref REF [A B C D E F]` resolves `REF` in the CerebroNexus checkout, `--cerebro-repo DIR` or `CEREBRONEXUS_REPO` (required, no default), installs that commit into its own library (`_shared/revision.sh`), then runs the experiments in order into a new `results/<run>/`. R packages and Chrome for chromote are recorded in `results/environment_*.txt`. On Windows experiment C publishes below a short folder, `BV_SHORT_ROOT` (default `C:/cnxv`), because its stage paths pass the 259-character limit below the data folder.
4. **Figures**: `run.sh figures` draws S11 and S12 from the newest `results/<run>/` into `figures/` and checks them (`scripts/figures.R`, `_shared/check_figures.R`).

Logs are in `results/logs/`. Use your own R on macOS (Nix's cairo writes spaces as Type 3 fonts).

## Input provenance

`results/inputs_provenance.csv` lists every input with its source URL, version, size, SHA-256, licence as the provider states it (and where that was read), and how to retrieve it:

| Input | Licence |
|---|---|
| 10x Xenium mouse brain CTX+HP outs bundle (3,479,544,713 bytes, SHA-256 `da383f55...b71f`) | CC BY 4.0, stated on the 10x Genomics dataset page |
| SeuratData `stxBrain` anterior1 (`stxBrain.SeuratData` 0.1.2) | CC BY 4.0, stated in the package DESCRIPTION |
| cellxgene `pbmc3k.h5ad` (SHA-256 `0db367b9...e038`) | not stated for the file; the cellxgene repository is MIT; the terms of the underlying 10x PBMC 3k data are not stated there |
| CerebroNexus `pbmc_seurat.rds`, `pbmc_SCE.rds` | package licence MIT; origin of the 80 cells not documented |
| arrow and `complete_viewer` fixtures | package licence MIT; synthetic |

No versioned archive identifier (for example a Zenodo DOI) exists yet for these inputs or for the derived files.

## Limits

- The Builder's browser UI was not driven; the headless route calls the same functions its server and tests call, in one R process (C uses child processes for the kills). The Viewer was driven in a real headless Chrome.
- D measures what the Viewer renders against what the Builder preview defines. The preview itself was not rendered: its transform was transcribed from `builder-spatial-canvas.js`. The "predicted" column transcribes the Viewer's `drawImage()`; it matched the measured residual wherever the image was in view, except the origin-centred combined case (340 predicted vs 268 measured).
- Viewer interactions that change the alignment after publication (the Viewer's own image controls) were not exercised.
- Xenium and Visium were run with every cell but with one tissue section each. The multi-section check used the package's synthetic `complete_viewer` fixture (real section structure, synthetic landmark pictures).
- This topic keeps no measurements: the `seconds` columns of its tables are
  diagnostics of one run on a laptop (C and B partly overlapped with D runs), not results, and no runtime from
  them is reported. Builder timings are `builder_performance`'s.
- E tested one host over loopback HTTP. TLS, reverse proxies and their logs, HTTP headers, multi-user hosting and the OS-level actor (another local user) were not exercised beyond file modes; see `THREAT_MODEL.md` for the scope. The Apps' upload UI was off. Per-dataset authorization does not exist (login is per App) and was not tested. The timeout was tested with a 1-minute copy, not the Builder's 15 minutes.
- E11 was stopped at recording what the second client receives at session start; no attempt was made to request further outputs through it.
- F1/F2 ran the Viewer's server functions on the App's own code and CRB, and loaded every App in headless Chrome, but did not drive the page's "Open JSON" file input or read the coverage readout from the page; the panel order of a View JSON is not used by the mapping code and was not varied. The "duplicate display labels" case was taken as IDs that differ only by case.
- F3 compressed H5 was made with the package route, since the Builder has no compression setting; the immune sidecar App was made with `createShinyApp()`, since the Builder writes no immune sidecar below 100,000 repertoire rows. The Immune repertoire page itself was not opened in the browser; the App was loaded on the Gene expression page.
