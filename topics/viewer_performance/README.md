# Viewer performance

- **Version**: pin (several: `--versions A B`)
- **Platform**: Windows
- **Run**: `bash topics/viewer_performance/run.sh help`
- **Results**: `results/` (a new run writes here; earlier ones, which the text below may describe, are in `archive/`)
- **Figures**: none (plot.R draws one on demand)

How long the main things take in the CerebroNexus Viewer, for two git revisions side by side. One script,
`perf.py`, one table.

```bash
python topics/viewer_performance/perf.py --data ../data/large-examples --versions master HEAD
```

`--versions` takes one or more git revisions of the CerebroNexus checkout (`--cerebro-repo`, default `../CerebroNexus`;
default `master HEAD`). With several, every round starts a Viewer of each, taking turns, so they all meet the same
state of the machine; with one, you get its numbers alone. For every dataset a fresh Chrome page is opened on each
Viewer and the scenarios are timed. The first round of each version is a warm-up and is dropped; the table shows the
median of the rest (`--rounds`, default 3) and, with several versions, the change against the first. It tests nothing
statistically: `--show-rounds` prints every round, and a change the rounds do not agree on is noise.

Every round is also written to `results/<date>_<time>.csv` (`--out` changes the file). To draw one or several of them:

```bash
Rscript topics/viewer_performance/plot.R figure.pdf topics/viewer_performance/results/20261123_1430.csv
```

Files of different runs can be drawn together, but numbers of different runs are only comparable to within the
machine's drift (it moved a Linked views opening from 7 s to 15 s once, when another job ran): put versions you want to
compare into one `--versions` list.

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
STANDARD). That harness itself is the git tag `viewer-perf-standard-blackbox-v10`. Its three helper files in
`standard/` (`cli.R`, `lib.R`, `proc.R`, with the sampler) stay because `builder_performance` and `app_export`
source them.
