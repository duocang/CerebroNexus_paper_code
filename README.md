# CerebroNexus paper code

Code, result tables and figures for the CerebroNexus manuscript. The package itself lives in [CerebroNexus](https://github.com/mihem/CerebroNexus).

## Redraw the figures

With Nix (the pinned environment in `default.nix`):

```bash
nix-shell --run "Rscript -e 'targets::tar_make()'"
```

With your own R:

```bash
Rscript install.R
Rscript -e 'targets::tar_make()'
```

Figures are written to `topics/<topic>/figures/`. GitHub Actions redraws them on every push and uploads them as the `figures` artifact.

## Layout

Everything for one topic lives in `topics/<topic>/`; only the pipeline, the environment and the pinned CerebroNexus
revision (`topics/cerebronexus.pin`) are shared. [`topics/README.md`](topics/README.md) lists the topics with what each
does, where it runs, how to start it (`bash topics/<topic>/run.sh help`) and where its results and figures are;
[`topics/STANDARDS.md`](topics/STANDARDS.md) is the one set of rules they follow.

```
_targets.R      the pipeline: sources topics/*/functions.R and topics/*/targets.R
default.nix     the one Nix environment (regenerate with generate_env.R)
install.R       installs the R packages without Nix
topics/<topic>/ README.md, run.sh, scripts/, results/, figures/, archive/
```

Run all tests from the repository root:

```bash
Rscript -e 'for (d in Sys.glob(c("topics/tests", "topics/*/tests"))) testthat::test_dir(d)'
```

## Run the benchmark

The H5 / BPCells / embedded storage benchmark needs Linux, lots of RAM and disk, and downloads about 18 GB of data on first use. It installs CerebroNexus from the commit in `topics/expression_backends/cerebronexus.lock` and runs in the Nix environment (`BENCH_NIX=0` uses your own R after `Rscript install.R benchmark`).

```bash
bash topics/expression_backends/run.sh quick    # small correctness check
bash topics/expression_backends/run.sh scale    # full study
bash topics/expression_backends/run.sh status   # progress and log
```

A run is published to `topics/expression_backends/data/<quick|scale>/` and `CURRENT` is pointed at it; the figures are drawn from the run `data/scale/CURRENT` names. Details: [topics/expression_backends/README.md](topics/expression_backends/README.md).

## Viewer benchmarks

How long the main things take in the CerebroNexus Viewer (opening, Linked views, the Spatial grid, Enlarge) is timed for two git revisions side by side, on Windows, on up to four large datasets (mouse brain 1.3M, CosMx NSCLC, Allen MERFISH 3.9M with 59 sections, Kukanja spinal cord with 52).

```bash
python topics/viewer_performance/perf.py --data ../data/large-examples --a master --b HEAD
```

See [topics/viewer_performance/README.md](topics/viewer_performance/README.md). The results of the earlier, larger harness are kept in `topics/viewer_performance/archive/`.

## Builder builds

`topics/builder/` rebuilds the two multi-format Builder examples cited in the manuscript, a Visium SpatialData sample store packed as a `.zip` (6,484 spots, two sections) and the minipbcite CITE-seq MuData file (411 cells, 29 antibody features), with CerebroNexus 6.0.0. It records the input URLs and SHA-256 checksums, the output CRB checksums and counts, and the console log with `sessionInfo()`; see [topics/builder/README.md](topics/builder/README.md).

```bash
Rscript --vanilla topics/builder/build_crbs.R <library with CerebroNexus 6.0.0> <folder with the two inputs> <output folder>
```

## Tool comparison

`topics/tool_comparison/` times CerebroNexus (the HEAD of the checkout next to this repository) against ShinyCell, iSEE, cellxgene and Vitessce on the first 10k / 100k / 500k cells of one data set: build, launch to the first plot (first start and started again), colouring by a gene, memory. One native Windows host, `python bench.py`, no frozen protocol. Each run is a folder in [topics/tool_comparison/runs/](topics/tool_comparison/runs); see [topics/tool_comparison/README.md](topics/tool_comparison/README.md).

## Notes

- Figures need Arial; set `ARIAL_DIR` if it is not found.
- Redrawn PDFs differ from the committed ones only by their creation date; commit them when a figure really changed.
- macOS: use your own R for the PDFs; in Nix the font audit fails because Nix's cairo writes spaces as Type 3 fonts.
- To update `default.nix`: `nix-shell -p rPackages.rix R --run "Rscript generate_env.R"` (on macOS run `export R_LIBS_USER=/nonexistent` first).
