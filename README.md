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

bash setup_env.sh  --ref v8.5.7 --cerebro-repo ../CerebroNexus           # once: R and Python packages
bash run_all.sh    --ref v8.5.7 --cerebro-repo ../CerebroNexus --check   # about a minute: is everything ready?
bash fetch_data.sh --ref v8.5.7 --cerebro-repo ../CerebroNexus           # optional: download the data first
bash run_all.sh    --ref v8.5.7 --cerebro-repo ../CerebroNexus           # every topic of this system
bash redraw_figures.sh
```

- `--ref` is the CerebroNexus revision to measure (a tag, branch or commit); there is no default.
- `--check` runs and downloads nothing (the first time it installs the revision, a few minutes). It checks the
  software, the packages, the installed revision, the download addresses, a Viewer drawing the example data in
  Chrome, the unit tests and the results check.
- The data go to `data/` in this repository (not committed). `run_all.sh` downloads or prepares what a topic needs
  before it runs; `fetch_data.sh` does only that, so the slow part (about 130 GB for every topic) can be done first.
- The results go to `topics/<topic>/results/`. Commit them with the redrawn figures.

### Run one topic, or a few

Name them after the other arguments (also with `--check` and `fetch_data.sh`); only their data are fetched:

```bash
bash run_all.sh --ref v8.5.7 --cerebro-repo ../CerebroNexus app_export
bash run_all.sh --ref v8.5.7 --cerebro-repo ../CerebroNexus viewer_performance tool_comparison
```

| Topic | Runs on |
|---|---|
| `viewer_performance`, `builder_performance`, `tool_comparison` | Windows (Git Bash) |
| `builder_formats`, `builder_validation`, `interface_figures`, `tcell_clone_tracking` | Linux or WSL |
| `app_export` | either |

Without topic names, `run_all.sh` runs every topic of the system it is on, so run it once on Windows and once on
Linux or WSL. `expression_backends` is frozen on an old revision and is not run.

## Tests

```bash
Rscript -e 'for (d in Sys.glob("topics/*/tests")) testthat::test_dir(d)'
```

The `expression_backends` tests need Linux.

## Layout

```
setup_env.sh        install the packages, once
fetch_data.sh       download and prepare the data of the topics
run_all.sh          run topics on one CerebroNexus revision
redraw_figures.sh   redraw and check every figure
topics/<topic>/     README.md, run.sh, scripts/, results/, figures/
topics/_shared/     code the topics share
data/               downloaded and prepared data (not committed)
```

[`topics/README.md`](topics/README.md) describes each topic; [`topics/STANDARDS.md`](topics/STANDARDS.md) has the
rules for results and figures.
