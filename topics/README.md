# Topics

One folder per piece of the manuscript. Every topic has the same layout, one entry point (`run.sh`) and the same
version rule: see [STANDARDS.md](STANDARDS.md). There is no pinned revision: a measuring step is given `--ref`.

| Topic | What it is | Version | Platform | Run | Results | Figures |
|---|---|---|---|---|---|---|
| [`viewer_performance`](viewer_performance) | page and action timings of the Viewer, revisions side by side | `--ref` (several: `--baseline`, `--versions`) | Windows | `run.sh help` | `results/pages/`, `results/spatial/` | `figures/` |
| [`builder_performance`](builder_performance) | Builder edit, import, Build and export times; streaming H5 writer | `--ref` (`--baseline`) | Windows | `run.sh help` | `results/builder/`, `results/h5_writer/` | none |
| [`app_export`](app_export) | time, memory and size of `createShinyApp()` | `--ref` | Windows or Linux | `run.sh help` | `results/` | none |
| [`tool_comparison`](tool_comparison) | timing, capability, selection and deployment against ShinyCell, iSEE, cellxgene, Vitessce | `--ref` | Windows | `run.sh help` | `results/timing/`, `results/capability/`, `results/deploy/` | `figures/` |
| [`builder_formats`](builder_formats) | Builder builds from a SpatialData zip and a CITE-seq MuData file | `--ref` | Linux (WSL) | `run.sh help` | `results/` | none |
| [`builder_validation`](builder_validation) | Builder tested on real data, experiments A to F | `--ref` | Linux (WSL) | `run.sh help` | `results/` | `figures/` |
| [`interface_figures`](interface_figures) | Figures 1–7 and S1–S2: Viewer and Builder screenshots and redrawn panels | `--ref` | Linux (WSL) | `run.sh help` | `results/` | `figures/` |
| [`tcell_clone_tracking`](tcell_clone_tracking) | one TCR clone followed across tumour, normal tissue and blood | `--ref` | Linux (WSL) | `run.sh help` | `results/` | `figures/` |
| [`expression_backends`](expression_backends) | H5, BPCells and embedded storage benchmark | frozen `17a6a35` | Linux (WSL) | `run.sh help` | `data/` | `figures/` |

Code several topics use (resolving and installing a revision, the statistics and run record of the measurements, the
figure helpers and the figure check, the contracts of the measuring suites and the check of their results) is in
[`_shared/`](_shared). Each measuring suite keeps only results of its current contract, measured by unchanged code, and
only its newest result set ([STANDARDS.md](STANDARDS.md) section 4, **Contracts**; `Rscript
topics/_shared/check_results.R`). Earlier results and superseded harnesses are in Git
history (the branch `backup/pre-refactor-20261129` is the last commit that has them all).

## Redraw and test

```bash
bash redraw_figures.sh                                                                             # figures from committed results
Rscript -e 'for (d in Sys.glob("topics/*/tests")) testthat::test_dir(d)'   # the tests of each harness
```
