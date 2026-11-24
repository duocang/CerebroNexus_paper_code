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

## Run a topic

Every topic starts the same way: `bash topics/<topic>/run.sh help` lists its steps (measure, compare, draw the figures).
What each topic does, where it runs and where its results and figures are is in [`topics/README.md`](topics/README.md).

## Notes

- Figures need Arial; set `ARIAL_DIR` if it is not found.
- Redrawn PDFs differ from the committed ones only by their creation date; commit them when a figure really changed.
- macOS: use your own R for the PDFs; in Nix the font audit fails because Nix's cairo writes spaces as Type 3 fonts.
- To update `default.nix`: `nix-shell -p rPackages.rix R --run "Rscript generate_env.R"` (on macOS run `export R_LIBS_USER=/nonexistent` first).
