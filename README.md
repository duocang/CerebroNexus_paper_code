# CerebroNexus paper code

Code, result tables and figures for the CerebroNexus manuscript. The package itself lives in [CerebroNexus](https://github.com/mihem/CerebroNexus).

## Redraw the figures

From the results committed under `topics/*/results/`; needs neither the large data sets nor CerebroNexus.

With Nix (the environment in `default.nix`):

```bash
nix-shell --run "bash redraw_figures.sh"
```

With your own R (Rscript, pdfinfo, pdffonts and pdfimages on PATH):

```bash
Rscript install.R
bash redraw_figures.sh                 # every topic, or name some: bash redraw_figures.sh tool_comparison
```

Figures are written to `topics/<topic>/figures/` and checked against the Genome Biology rules
(`topics/_shared/check_figures.R`). GitHub Actions redraws them on every push and uploads them as the `figures` artifact.

## Measure a CerebroNexus revision

There is no default revision: every measuring step needs `--ref <branch|tag|sha>`. The topics install that commit from
`git archive` into a library of its own and stop when the loaded CerebroNexus is not that commit and version.

```bash
bash run_all.sh --ref feat/builder-large-h5ad viewer_performance builder_performance app_export   # several topics, one commit
bash topics/<topic>/run.sh help                                                                  # one topic
```

`run_all.sh` resolves `--ref` to one commit at the start and passes it to every topic, so a branch that moves during the
run does not split it. Large inputs are read from `../data/large-examples-857` (`--large-examples DIR` or
`CNX_LARGE_EXAMPLES`).

## Layout

```
run_all.sh          several topics on one resolved commit
redraw_figures.sh   every figure from the committed results, then the figure check
default.nix         the one Nix environment (regenerate with generate_env.R)
install.R           installs the R packages without Nix
topics/<topic>/     README.md, run.sh, scripts/, results/, figures/ (tests/ where the harness has unit tests)
topics/_shared/     revision resolution and install, measurement statistics, figure rules and check
```

[`topics/README.md`](topics/README.md) lists the topics; [`topics/STANDARDS.md`](topics/STANDARDS.md) is the one set
of rules they follow.

Run all tests from the repository root:

```bash
Rscript -e 'for (d in Sys.glob(c("topics/_shared/tests", "topics/*/tests"))) testthat::test_dir(d)'
```

## Notes

- Figures need Arial; set `ARIAL_DIR` if it is not found. The figure check fails on any other font.
- Redrawn PDFs differ from the committed ones only by their creation date; commit them when a figure really changed.
- macOS: use your own R for the PDFs; in Nix the font audit fails because Nix's cairo writes spaces as Type 3 fonts.
- To update `default.nix`: `nix-shell -p rPackages.rix R --run "Rscript generate_env.R"` (on macOS run `export R_LIBS_USER=/nonexistent` first).
