# CerebroNexus paper code

Code, results and figures of the CerebroNexus manuscript. The package itself is
[mihem/CerebroNexus](https://github.com/mihem/CerebroNexus).

## Redraw the figures

From the results in this repository; no large data and no CerebroNexus needed. Needs R 4.6.1, the Arial font and
poppler (`pdfinfo`, `pdffonts`, `pdfimages`).

```bash
Rscript install.R
bash redraw_figures.sh
```

The figures are written to `topics/<topic>/figures/` and checked against the journal's rules. A figure whose results
are not measured yet is skipped, and the script ends with status 3.

## Run the measurements

Needs R 4.6.1, Git, curl and unzip; on Windows also Rtools, [uv](https://docs.astral.sh/uv/), Node.js and Google
Chrome. Plan for about 200 GB of disk.

```bash
git clone https://github.com/duocang/CerebroNexus_paper_code.git
git clone https://github.com/mihem/CerebroNexus.git
cd CerebroNexus_paper_code

bash setup_env.sh --ref v8.5.7 --cerebro-repo ../CerebroNexus   # once: R and Python packages
bash run_all.sh   --ref v8.5.7 --cerebro-repo ../CerebroNexus   # every topic of this system
bash redraw_figures.sh
```

- `--ref` is the CerebroNexus revision to measure (a tag, branch or commit); there is no default.
- Windows (Git Bash) runs `viewer_performance`, `builder_performance`, `app_export` and `tool_comparison`.
  Linux or WSL runs `builder_formats`, `builder_validation`, `interface_figures` and `tcell_clone_tracking`.
  Run `run_all.sh` once on each.
- To run one topic, name it: `bash run_all.sh --ref v8.5.7 --cerebro-repo ../CerebroNexus app_export`.
- The data go to `data/` in this repository (not committed). What a topic needs is downloaded or prepared before it
  runs; the first run takes long.
- The results go to `topics/<topic>/results/`. Commit them with the redrawn figures.

## Tests

```bash
Rscript -e 'for (d in Sys.glob("topics/*/tests")) testthat::test_dir(d)'
```

The `expression_backends` tests need Linux.

## Layout

```
setup_env.sh        install the packages, once
run_all.sh          run topics on one CerebroNexus revision
redraw_figures.sh   redraw and check every figure
topics/<topic>/     README.md, run.sh, scripts/, results/, figures/
topics/_shared/     code the topics share
data/               downloaded and prepared data (not committed)
```

[`topics/README.md`](topics/README.md) describes each topic; [`topics/STANDARDS.md`](topics/STANDARDS.md) has the
rules for results and figures.
