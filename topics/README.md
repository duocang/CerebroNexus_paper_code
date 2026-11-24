# Topics

One folder per piece of the manuscript. Every topic has the same layout, one entry point (`run.sh`) and the same
version rule: see [STANDARDS.md](STANDARDS.md). The revision they use is in [cerebronexus.pin](cerebronexus.pin).

| Topic | What it is | Version | Platform | Run | Results | Figures |
|---|---|---|---|---|---|---|
| [`viewer_performance`](viewer_performance) | page and action timings of the Viewer, revisions side by side | pin, or several | Windows | `run.sh help` | `results/` | `figures/` |
| [`builder_performance`](builder_performance) | Builder edit, import, Build and export times | pin | Windows | `run.sh help` | `results/` | none |
| [`app_export`](app_export) | time, memory and size of `createShinyApp()` | pin | Windows or Linux | `run.sh help` | `results/` | none |
| [`tool_comparison`](tool_comparison) | start and gene-switching time against ShinyCell, iSEE, cellxgene, Vitessce | pin | Windows | `run.sh help` | `results/` | `figures/` |
| [`builder`](builder) | Builder builds from a SpatialData zip and a CITE-seq MuData file | pin | Linux (WSL) | `run.sh help` | `results/` | none |
| [`builder_validation`](builder_validation) | Builder tested on real data, experiments A to F | pin | Linux (WSL) | `run.sh help` | `results/` | `figures/` |
| [`interface_figures`](interface_figures) | Figures 1–7 and S1–S2: Viewer and Builder screenshots and redrawn panels | pin | Linux (WSL) | `run.sh help` | `results/` | `figures/` |
| [`tcell_clone_tracking`](tcell_clone_tracking) | one TCR clone followed across tumour, normal tissue and blood | pin | Linux (WSL) | `run.sh help` | `results/` | `figures/` |
| [`expression_backends`](expression_backends) | H5, BPCells and embedded storage benchmark | frozen `17a6a35` | Linux (WSL) | `run.sh help` | `data/` | `figures/` |

Each topic's `archive/` holds earlier results (before the pin moved to 8.4.10) and what was superseded. Code several topics use (reading the pin, the statistics and run record of the measurements, the figure helpers and the figure check) is in [`_shared/`](_shared).

## Redraw and test

```bash
Rscript -e 'targets::tar_make()'                                                    # figures whose inputs are committed
Rscript -e 'for (d in Sys.glob(c("topics/tests", "topics/*/tests"))) testthat::test_dir(d)'            # the layout, the pin and the tests of each harness
```
