# Viewer performance

- **Version**: pin (several: `--versions A B`)
- **Platform**: Windows
- **Run**: `bash topics/viewer_performance/run.sh help`
- **Results**: `results/` (a new run writes here; earlier ones, which the text below may describe, are in `archive/`)
- **Figures**: `figures/` (`run.sh figures`)

How long the main things take in the CerebroNexus Viewer, for one or more git revisions side by side.

```bash
bash topics/viewer_performance/run.sh run --data ../data/large-examples                       # the pin
bash topics/viewer_performance/run.sh run --data ../data/large-examples --versions master HEAD  # a comparison
bash topics/viewer_performance/run.sh run --data ../data/large-examples --versions X X          # the noise of the machine
```

`--versions` takes git revisions of the CerebroNexus checkout (`--cerebro-repo`, default `../CerebroNexus`); with none
named it measures the commit in `../cerebronexus.pin`. With several, every round starts a Viewer of each, taking
turns (the order rotates), so they all meet the same state of the machine. For every dataset a fresh Chrome page is
opened on each Viewer and the scenarios are timed. The machine has to be quiet (below 15 % CPU, whole machine) before
each session. The first round of each revision is a warm-up and is dropped; `--rounds` (default 5) measured rounds
follow.

A run is a folder `results/<date>_<time>_<revisions>/`:

| File | Holds |
|---|---|
| `manifest.tsv` | the commits of the revisions, the rounds, the datasets and their sizes, Chrome and the machine, the harness commit, failed and busy sessions |
| `raw.tsv` | every observation: `round`, `scenario` (the dataset), `revision`, `metric`, `value_ms` |
| `summary.md` | the verdicts: every revision against the first (`--baseline` changes it) per dataset and measure |

The verdict is the rule of [`../STANDARDS.md`](../STANDARDS.md) section 4, written by `scripts/compare.R` (`run.sh compare`
re-does it): the exact rank-sum test over the rounds gives p <= 0.05 **and** the medians differ by more than 3 % and
more than one frame (16.7 ms), else `not resolved`; with fewer than 5 rounds `too few rounds`. `--versions X X`
gives the noise: nothing smaller than what two copies of one revision show is a result. Numbers of different runs are
only comparable to within the machine's drift: put the revisions you want to compare into one `--versions` list.
`run.sh figures` draws `figures/fig-viewer-performance` from the newest run (or the run folders you name) and checks it.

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
- The prepared datasets below `--data` (or `PERF_DATA`):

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

## Older results

`archive/` keeps what the earlier, much larger harness produced (`archive/runs`, the figure, its README and
STANDARD). That harness itself is the git tag `viewer-perf-standard-blackbox-v10`. Its helpers that
`builder_performance` and `app_export` still use are in [`../_shared/measure`](../_shared/measure); the whole of the
earlier code is in `archive/harness-blackbox-v10/`.
