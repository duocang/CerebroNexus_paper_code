# Viewer performance

- **Version**: `--ref` (several: `--baseline B` / `--versions A B`)
- **Platform**: Windows
- **Run**: `bash topics/viewer_performance/run.sh help`
- **Results**: `results/pages/<run>/`, `results/spatial/<run>/` (a new run writes a new folder; earlier runs are in Git history)
- **Figures**: `figures/` (`run.sh figures`)

Two suites, which answer different questions and both stay:

| Suite | What it measures | Step | Code |
|---|---|---|---|
| **pages** | how fast every page of the Viewer opens and how fast its main controls answer (17 pages, about 20 in-page actions), cold and warm, with the memory of the server and of Chrome | `run` | `scripts/pages/` |
| **spatial** | the multi-section Spatial grid on large spatial datasets: Linked views, the grid, Enlarge and Restore, for several revisions in turn | `spatial` | `scripts/spatial/` |

Both follow the rules of [`../STANDARDS.md`](../STANDARDS.md) section 4 (fresh process per session, revisions in turn,
at least 5 rounds, rank-sum decision rule, idle machine, a run record); the pages suite also has the GPU tier
(`run.sh gpu`). Its protocol is in [PROTOCOL.md](PROTOCOL.md).

## The pages suite
Measures how fast the CerebroNexus Viewer's pages open, how fast the main controls on each page respond, and
how much memory it uses, for one CerebroNexus revision at a time. Each run is saved under [`results/`](results) in a
folder named after the CerebroNexus version and the date; [`scripts/pages/compare.R`](scripts/pages/compare.R) compares
two of them. How it measures is in [PROTOCOL.md](PROTOCOL.md).

### Before you start

- Windows (the reference platform; Linux works too, see STANDARD section 5), with R (packages `chromote`, `processx`, `ps`, `jsonlite`, `png`, `base64enc`, `testthat`), Chrome and Git.
- The CerebroNexus checkout, `--cerebro-repo DIR` or `CEREBRONEXUS_REPO` (required, no default). A baseline revision needs the data prepared with it: `--baseline-large-examples DIR` (pages) or `--baseline-data DIR` (spatial), the same folder for a noise run. `PERF_CACHE=DIR` moves the cache of sources and libraries; `PERF_RCACHE=DIR` the servers' cache directories (keep it short: default `C:/cnxp` on Windows, STANDARD.md section 1).
- The large example datasets, prepared once with CerebroNexus (`Rscript run-demo.R --prepare-only --cosmx` in
  its checkout). The folder must contain:

  | Dataset | File below the folder |
  |---|---|
  | `1m`: 10x E18 mouse brain, 1.3 M cells | `1m/prepared/cerebro_mouse_brain_1m.crb` |
  | `ren`: Ren et al. COVID-19, 1.46 M cells, TCR and BCR | `ren/prepared/cerebro_ren_covid_1.46m.crb` |
  | `cosmx`: CosMx NSCLC, 800 k cells | `cosmx/prepared/cerebro_cosmx_nsclc.crb` |

  Each CRB needs its `.h5` sidecar and `.viewer` folder beside it. The list is [`scripts/pages/fixtures.tsv`](scripts/pages/fixtures.tsv).
- Run every command from the root of this repository.

### Measure one revision

```bash
bash topics/viewer_performance/run.sh run --ref feat/x --large-examples ../data/large-examples-857
```

`--large-examples` is required and has no default; give it relative to the current folder or as an absolute
path. Options:

| Option | Meaning |
|---|---|
| `--ref REF` | the CerebroNexus revision to measure (required, no default; only committed code is measured; `--candidate` is the old name) |
| `--baseline REF` | a second revision, measured in the same run with the sessions of the two taking turns (see "Measure a change" below) |
| `--cerebro-repo DIR` | the CerebroNexus checkout (or `CEREBRONEXUS_REPO`; required) |
| `--rounds N` | how often every page is measured (default 7; with 5 or fewer, `compare.R` cannot call anything slower or faster among the rows of a full plan) |
| `--pages a,b` | only these pages and their actions, while working on them; the folder name ends in `_partial` |

The servers of a run keep their files (the finished page, first views, cell names) in a cache directory of
that run, not in yours, so a run neither finds what another revision left nor leaves anything behind. Close
other work first: a session waits until the whole machine is below 15 % CPU, for up to 10 minutes
(`PERF_IDLE_MAX_S=seconds` changes that), and then starts anyway and is marked.

Every page is measured **once, on one dataset** ([`scripts/pages/coverage.tsv`](scripts/pages/coverage.tsv)):

| Dataset | Pages |
|---|---|
| `1m` | Data info, Projection, Linked views, Groups, Gene expression, Trajectory, Colour management, Gene ID conversion, About |
| `ren` | Immune repertoire, HLA & TCR motifs, Extra material |
| `cosmx` | Spatial |
| demo CRBs that ship with CerebroNexus | Marker genes, Most expressed genes, Enriched pathways (`example`), Trekker (`demo_trekker`): none of the large datasets has them |

The Projection page is also measured from the start: Chrome navigates to a Viewer that has just started and
the clock runs to the first frame that shows the projection, the same event the tool comparison times for the
other viewers. Twice: with an emptied cache directory, as on a new installation (`first_start`, "From page
load, nothing kept"), and with what earlier sessions left (`first_plot`, "From page load"). The rows sit under
Projection in `figures/` and `summary.md`; `first_plot_ms` in `pages.tsv`, and `start_plot_ms`, the same frame from the launch of the R server, which is the number to compare across revisions; `plot.R --metric first_plot_ms`
draws only them.

Every round ends with a **tour** per revision: one session opens the Viewer, stays 15 s on the page it opens on, and then
opens the other pages of `1m` one after another, 1.5 s apart, without waiting for a quiet server (visit `tour`). The `cold`
rows say what a page costs on its own, the `tour` rows what a visitor who goes on from page to page waits.

After a page opens, its actions run on it ([`scripts/pages/actions.tsv`](scripts/pages/actions.tsv)): switching the
dataset and back, colouring by another column, zooming, a lasso selection, another grouping, plot type and
percent switch on Groups, one gene and then 12 genes on Gene expression, the next tab, section or content on
the other pages.

### Results

```
results/cerebronexus-<version>_<YYYYMMDD-HHMMSS>_<sha7>/
  summary.md     read this first: every page and action, memory per dataset, server steps
  pages.tsv      one row per page and action: medians over the rounds (what compare.R reads)
  raw.tsv        every observation
  manifest.tsv   revision, version, machine, datasets (path, checksum, size), plan checksum
  plan.tsv, schedule.tsv, server.tsv
  logs/          per-session logs and CPU/memory traces (not committed)
```

Commit the run folder (without `logs/`, which is ignored).

### Measure a change

To say that revision B is faster or slower than revision A, measure both in one run:

```bash
bash topics/viewer_performance/run.sh run --large-examples ../data/large-examples-857 --ref B --baseline A
```

The same page is measured for one revision and at once for the other, round after round, so both meet the
same machine. Each revision gets its own run folder; the command to compare them is printed at the end. Two
runs made on different days can be compared too, but a busier machine on one of the days then looks like a
change in the code.

A pair of revisions takes about 3 hours with the default 7 rounds. Start it as a process of its own, so that
closing the terminal or the session that started it does not stop it half way (a stopped run keeps its
folder with `_partial`), for example from PowerShell:

```powershell
Start-Process Rscript -ArgumentList "topics/viewer_performance/scripts/pages/run.R --large-examples ../data/large-examples-857 --ref B --baseline A" -RedirectStandardOutput run.log -RedirectStandardError run.err -WindowStyle Minimized
```

Once per machine, measure a revision against itself (`--ref A --baseline A`; the second folder ends in
`_base`): what `compare.R` reports for that pair is the noise, and nothing smaller can be claimed.

### Compare two runs

```bash
bash topics/viewer_performance/run.sh compare cerebronexus-5.3.0_... cerebronexus-5.4.0_... [--metric first_plot_ms] [--out compare.md]
```

Prints, per page and action, the median in A and in B, the difference, the rounds behind it and the p-value of
an exact rank-sum test over those rounds, server busy time and R memory. A row is `slower` or `faster` when
p <= 0.05 and the medians differ by more than one frame; `not resolved` when the run cannot show a
difference; `too few rounds` when it could not have shown one (three rounds against three). It says whether
the two runs were made together, and when they were not made on the same machine, plan or datasets. Runs of
different contracts are refused: their harnesses differ, so their numbers do not compare. The start rows are
compared from the launch of R (`start_plot_ms`), and the `initial` visit is `not comparable` (its start is not the
same event in every revision; `../STANDARDS.md` section 4, **Contracts**). The rule is in
[PROTOCOL.md](PROTOCOL.md), section 6.

### The figure

```bash
Rscript topics/viewer_performance/scripts/pages/plot.R [RUN ...] [--out figure.pdf] [--metric server_busy_ms]
```

Without RUN, `figures/fig-viewer-pages` is drawn from the current result set of `results/pages/`: the folders of the
newest `--baseline` run of the current contract, with measuring code unchanged (`../_shared/check_results.R`). A RUN
must be of the current contract, and several RUNs must come from one `--baseline` run: runs measured on different
days, or by an earlier harness, are never drawn side by side.

One row per page and action, one colour per revision: the median over rounds, with a line from the fastest to the
slowest round, on a log time axis. On the KPI:

- the start rows (`first_start`, `first_plot`) are timed from the launch of R to the first plot (`start_plot_ms`),
  the same event in every revision; from Chrome's navigation a revision that answers only once its data is read
  (8.0.0) would keep that time off the clock;
- the `initial` visit is left out: older revisions open on Data info, 8.2.1 and later are taken there while loading;
- a median below the run's time between two frames is drawn open: the capture does not resolve it.

The figure follows the Genome Biology rules used for `topics/expression_backends`: a vector PDF 170 mm wide
and at most 225 mm tall, Arial 7 pt, lines of at least 0.25 pt, legend in the figure, no title. A PNG at 300 dpi is
written beside it. `--metric` takes any column of `pages.tsv`; `--allow-font-substitute` draws a draft when Arial
and Helvetica are not installed.

### Other commands

```bash
Rscript -e 'testthat::test_dir("topics/viewer_performance/tests")'                           # unit tests
Rscript topics/viewer_performance/standard/gpu/run.R --ref HEAD --baseline origin/master # GPU point renderer alone
```

### History

The earlier version of this folder (tiers L0 to L2 comparing two revisions in one run with a PASS / FAIL
verdict, a journey session per dataset, the Ren BPCells / HDF5 figure) is in Git history before this change.
The BPCells / HDF5 comparison lives in `topics/expression_backends`.

## The spatial suite
The spatial suite times the multi-section Spatial grid on large spatial datasets, for one or more git revisions side by side.

```bash
bash topics/viewer_performance/run.sh spatial --data ../data/large-examples-857 --ref feat/x          # one revision
bash topics/viewer_performance/run.sh spatial --data ../data/large-examples-857 --versions master HEAD  # a comparison
bash topics/viewer_performance/run.sh spatial --data ../data/large-examples-857 --versions X X          # the noise of the machine
```

`--versions` takes git revisions of the CerebroNexus checkout (`--cerebro-repo` or `CEREBRONEXUS_REPO`, required); with none
named it measures the one `--ref` names. With several, every round starts a Viewer of each, taking
turns (the order rotates), so they all meet the same state of the machine. For every dataset a fresh Chrome page is
opened on each Viewer and the scenarios are timed. The machine has to be quiet (below 15 % CPU, whole machine; a session waits up to 600 s, `PERF_IDLE_MAX_S`) before
each session. The first round of each revision is a warm-up and is dropped; `--rounds` (default 5) measured rounds
follow.

A run is a folder `results/<date>_<time>_<revisions>/` (the pages suite writes `results/cerebronexus-<version>_...` folders; they sit side by side):

| File | Holds |
|---|---|
| `manifest.tsv` | the commits of the revisions, the rounds, the datasets and their sizes, Chrome and the machine, the harness commit, failed and busy sessions |
| `raw.tsv` | every observation: `round`, `scenario` (the dataset), `revision`, `metric`, `value_ms` |
| `summary.md` | the verdicts: every revision against the first (`--baseline` changes it) per dataset and measure |

The verdict is the rule of [`../STANDARDS.md`](../STANDARDS.md) section 4, written by `scripts/spatial/compare.R` (`run.sh compare-spatial`
re-does it): the exact rank-sum test over the rounds gives p <= 0.05 **and** the medians differ by more than 3 % and
more than one frame (16.7 ms), else `not resolved`; with fewer than 5 rounds `too few rounds`. `--versions X X`
gives the noise: nothing smaller than what two copies of one revision show is a result. Numbers of different runs are
not compared: put the revisions you want to compare into one `--versions` list. `run.sh figures` draws
`figures/fig-viewer-spatial*` from the current result set (one run of the current contract) and checks it; until
there is one, the step reports the figures as missing.

| Measure | What is timed |
|---|---|
| `load` | the Viewer opened on the dataset, until its pages are listed |
| `overview` | Projection tab: click until the first points are drawn |
| `linked` | Linked views: click until it is ready |
| `grid_first`, `grid_screen` | Spatial: click until the first panel / every panel on screen is drawn |
| `enlarge`, `restore` | Spatial grid: the longest gap between two frames while a panel is enlarged / restored |

A revision without the Spatial grid draws one section where the other draws all of them: compare `grid_*` with that
in mind. A measure that does not apply to a revision (no Enlarge in `master`) is left out.

## What you need

- Windows, Chrome, Python with `playwright` (`topics/tool_comparison/env/py` has one), R with `pkgload` and the
  packages CerebroNexus needs. Chrome runs with the machine's GPU; `--chrome-args "--use-adapter-luid=0,84313"`
  picks the Intel GPU instead.
- The prepared datasets below `--data` (or `CNX_LARGE_EXAMPLES`; required):

  | Dataset | File |
  |---|---|
  | `1m`, mouse brain 1.3 M cells | `1m/prepared/cerebro_mouse_brain_1m.crb` |
  | `cosmx`, NSCLC 800 k cells, 8 sections | `cosmx/prepared/cerebro_cosmx_nsclc.crb` |
  | `allen`, MERFISH 3.9 M cells, 59 sections | `allen/prepared/cerebro_allen_merfish.crb` |
  | `eae`, Kukanja spinal cord, 52 sections | `eae/prepared/cerebro_kukanja_eae.crb` |

  Prepare them with `Rscript run-demo.R --prepare-only --data=1m,cosmx,allen,eae` in the CerebroNexus checkout and
  link or copy the folders. A CRB written by an older CerebroNexus is refused ("retired format"): prepare it again.
- A quiet machine. Close other work, and other sessions that use the CPU, first: a busy machine moves every number.
- `--work` (or `PERF_WORK`) is where the sources of the revisions and the Viewer cache go (default: a temporary folder).

## Results kept

Only results of the current contracts (`../_shared/harness.tsv`: `blackbox-v10` for pages, `viewer-perf-v1` for
spatial) and only the newest result set of each suite are kept; `../_shared/check_results.R` fails otherwise
(`../STANDARDS.md` section 4, **Contracts**). `results/pages/` holds the paired run of 2026-11-30, 8.5.7 against
8.0.0, each reading data prepared by itself (8.0.0 cannot read the CRBs of 8.5.7: `--baseline-large-examples`).
`results/spatial/` has no run of the current harness yet. Every earlier run (5.3.1 to 8.5.7, measured on their own
dates and by earlier harnesses) is in Git history.
