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

Runs in Git Bash on Windows or in bash on Linux. Needs R 4.6.1 (on Windows with Rtools), Git, curl, unzip,
[uv](https://docs.astral.sh/uv/), Node.js and Google Chrome, and about 200 GB of disk. What the system is does not
matter; the GPU does: see [GPU](#gpu).

```bash
git clone https://github.com/duocang/CerebroNexus_paper_code.git
git clone https://github.com/mihem/CerebroNexus.git
cd CerebroNexus_paper_code

bash setup_env.sh  --ref v8.5.10 --cerebro-repo ../CerebroNexus           # once: R and Python packages
bash run_all.sh    --ref v8.5.10 --cerebro-repo ../CerebroNexus --check   # about a minute: is everything ready?
bash fetch_data.sh --ref v8.5.10 --cerebro-repo ../CerebroNexus           # optional: download the data first
bash run_all.sh    --ref v8.5.10 --cerebro-repo ../CerebroNexus           # every topic, then its figures
bash redraw_figures.sh                                                    # optional: all figures again, checked
```

- `--ref` is the CerebroNexus revision to measure (a tag, branch or commit); there is no default.
- `--check` runs and downloads nothing (the first time it installs the revision, a few minutes). It checks the
  software, the packages, the installed revision, whether Chrome draws on a hardware GPU, the download addresses, a
  Viewer drawing the example data in Chrome, the unit tests and the results check.
- The data go to `data/` in this repository (not committed). `run_all.sh` downloads or prepares what a topic needs
  before it runs; `fetch_data.sh` does only that, so the slow part (about 130 GB for every topic) can be done first.
- The results go to `topics/<topic>/results/`. Commit them with the redrawn figures.
- One checkout per system: `setup_env.sh` puts system-specific environments into `topics/tool_comparison/env/`, so
  WSL does not share the Windows checkout (clone the repositories inside WSL instead).

### GPU

The timings of what Chrome draws (`viewer_performance`, `tool_comparison`) are only taken with Chrome on a hardware
GPU. Each run finds the way itself (`topics/_shared/gpu.R`) and records it in its manifest (`renderer`,
`chrome_mode`, `chrome_webgpu`): Chrome headless if that reaches the GPU, else with a window (WSL and some Linux
desktops: keep the window visible while it runs); WebGPU, which the Viewer prefers, unless its adapter is a software
one, and then WebGL2. Without a GPU in any of these ways the run stops, and `--check` says so first. The GPU used is
the one the system gives Chrome; with two, pick one before the run:

| System | Discrete GPU |
|---|---|
| Windows | Settings > Display > Graphics: Chrome on "High performance" (or `PERF_CHROME_ARGS="--use-adapter-luid=..."`) |
| WSL | `export MESA_D3D12_DEFAULT_ADAPTER_NAME=NVIDIA` (the default is the first adapter, often the integrated one) |
| Linux | Mesa: `export DRI_PRIME=1`; NVIDIA: `export __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia` |

### Run one topic, or a few

Name them after the other arguments (also with `--check` and `fetch_data.sh`); only their data are fetched:

```bash
bash run_all.sh --ref v8.5.10 --cerebro-repo ../CerebroNexus app_export
bash run_all.sh --ref v8.5.10 --cerebro-repo ../CerebroNexus viewer_performance tool_comparison
```

Without topic names, `run_all.sh` runs every topic; each topic draws its figures from the new results right after it is measured. `expression_backends` is frozen on an old revision and is not run.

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
