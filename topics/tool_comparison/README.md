# Tool comparison

- **Version**: pin
- **Platform**: Windows (Git Bash)
- **Run**: `bash topics/tool_comparison/run.sh help`
- **Results**: `results/` (a new run writes here; earlier ones, which the text below may describe, are in `archive/`)
- **Figures**: `figures/`

How long do five single-cell viewers take on the same data and machine: CerebroNexus (embedded and HDF5 expression layer), ShinyCell,
iSEE, cellxgene, Vitessce, on the first 5,000 to 100,000 cells of the 10x E18 mouse brain and on all 1,306,127 of them.
The comparison has four suites that answer different questions; none of them replaces another:

| Suite | Question | Step | Code | Round-2 tables and figures |
|---|---|---|---|---|
| Timing | how long do build, start, start again and colouring by genes take, and how much memory | `run` | `scripts/bench.py` | `figures/fig-tool-timing` |
| Capability and selection (Task 1, 2) | what does each tool import and show (embeddings, clusters, TCR, spatial, image, duplicated names), and how well do its attribute, lasso and box selections hit a truth set | `capability` | `scripts/tasks/task1`, `task2`, `scripts/report/aggregate_task*.py` | `figures/fig-tool-capability`, `archive/round2/figures/fig-tool-comparison` |
| Deploy and recovery (Task 4) | build and deploy time, login, data served without it, state after a restart, an update killed halfway | `deploy` | `scripts/tasks/task4` | `archive/round2/figures/fig-tool-comparison-task4` (Supplementary Figure S13) |
| Screenshot panels | the same view in five tools, and the Visium spatial view | `panels` | `scripts/report/capture_figures.py` | method in `docs/FIGURES.md` |

The table below lists what the timing suite measures, and the Run section describes it. The capability, selection and deploy suites were measured in round 2 on CerebroNexus 6.0.0
(`archive/round2/`: the result tables, the figures, `SUMMARY.md`, `environment.json`, the input hashes); they have
to be run again on the pinned revision before their numbers are quoted for it. `docs/PROTOCOL.md` (round 2: inputs
I1 to I4, grades, truth sets, the ink rule), `docs/PROTOCOL_task4.md` and `docs/PROTOCOL_round3.md` (the gene sweep,
the start classes, the fairness rules) carry the methods.

| Measured | What |
|---|---|
| Build | the documented route from the `.h5ad` to what the viewer reads |
| Start | launching the server to the first plot on screen, with an empty cache |
| Start again | the same app once more, with what the first start left in its cache |
| Colour by a gene | the gesture to the last frame that changes: the first gene (nothing warm) and the next 19 |
| Memory | peak resident memory of the server and of Chrome during a start |

At 1.3 M cells the matrix does not fit a `dgCMatrix` (at most 2^31-1 non-zeros), so CerebroNexus (embedded), ShinyCell and iSEE are skipped there and
recorded as `skipped`.

## Run

Native Windows (Chrome uses the GPU), Git Bash, R 4.6.1, from the repository root (`run.sh` uses `env/py` when it exists). CerebroNexus is the commit of `../cerebronexus.pin`, taken from `../../../CerebroNexus` (or `--candidate REF`),
installed from `git archive`; its commit and version are written into the run and nowhere else.

```bash
bash topics/tool_comparison/run.sh run                                        # every tool, 7 tiers: hours
bash topics/tool_comparison/run.sh run --tiers 5000 --reps 1 --genes 3        # a quick look
bash topics/tool_comparison/run.sh run --candidate integration/8.4.1 --resume results/X   # continue a run
bash topics/tool_comparison/run.sh figures                                    # figures/ from the newest run, then the rule check
```

The machine must be otherwise idle: no WSL, no builds, no tests while it runs.

`results/<date>_<commit>/` holds `summary.md` (read first), `builds.tsv`, `starts.tsv`, `genes.tsv` (one row per measurement) and `manifest.tsv` (commit,
machine, browser, tool versions). Nothing is overwritten; to measure again, run again.

## Files

```
scripts/bench.py   the run: build, start, start again, genes
scripts/lib.py     processes, the CerebroNexus install, Chrome, the first-plot rule
scripts/drive.py   how each viewer is told to colour by a gene
scripts/tools/     build and serve scripts, one per viewer
scripts/setup/     inputs (prep_inputs*.py, subset_tiers.py) and the R library (r_env.R)
scripts/plot.R     figures/fig-tool-timing, figures/fig-tool-capability
features/          capability.csv, selection.csv: measured once, earlier, not by bench.py (see its README)
data/ env/         inputs and environments, not committed
```

## How it is measured

- **Clock.** One Python process starts every server and the browser; all times are `time.perf_counter()`.
- **Start.** Spawn to the first HTTP 200 (`t_ready`, a TCP probe every 5 ms); then a new Chrome opens the viewer and the time to the first plot counts from that navigation.
  Nobody clicks: CerebroNexus is opened by its page link (`/?page=projection`), the others show their plot on their first page.
- **First plot.** Viewport screenshots back to back (about 0.1 s). A frame shows the plot when its element is at least 200 x 200 px, at least 0.3 % of its pixels are ink
  (more than 60 from the element's most frequent colour on the 0-255 RGB scale, and dark or coloured) and the ink covers at least 16 of its 8 x 8 blocks; the first plot is the first of two
  frames in a row that show it. This rule is this topic's own: the other viewers do not mark their plots the way the CerebroNexus Viewer does (`viewer_performance` reads the point count of its canvas), so a plot is recognised by its pixels, with the ink share set at 0.3 %: at 5,000 cells a plot is thin (Vitessce draws 0.9 %).
- **Again.** Each pair of starts has its own cache directory (`R_USER_CACHE_DIR`). The viewers that keep nothing there start twice the same way.
- **Genes.** One session per tool and tier: open the plot, go to the gene control, colour by 20 genes in the same order (`data/inputs/sweep_genes.txt`). Time = the gesture
  to the last frame that differs from the final one (2 s unchanged = settled).
- **Repeats.** Five pairs of starts (`--reps`), one build and one gene session per tool and tier; medians with ranges. Each start waits for the whole machine to be below 15 % CPU. The tools are different programs, so no test between them is drawn: the ranges show what the rounds agree on.

## Figures

`run.sh figures` (`scripts/plot.R`) draws two files into `figures/` (170 mm wide, Arial 7 pt, vector PDF with embedded fonts and a 300 dpi PNG):
`fig-tool-timing` (scorecard at 100,000 and 1.3 M cells, and how start, colouring by a gene, memory and build time grow with the number of cells)
and `fig-tool-capability` (what each viewer does with the default import call, and how well a selection can be taken out of it;
from `features/`, not from `bench.py`). The text size is 7 pt at least.

## Limits

- One machine, one OS, one GPU: absolute numbers do not transfer.
- Frames are 0.1 s apart; differences below 0.2 s are not results.
- The gene gesture includes typing and choosing the entry; viewers that query their gene list on a server pay that too.
- cellxgene opens a dialog over its plot at start; its plot is seen behind it and the dialog is closed (by naming a directory) before the gene test.
- The OS file cache is not flushed.

## Fairness and conflict of interest

Rules that apply to every suite (`docs/PROTOCOL_round3.md`, section 15):

1. **Frozen first.** The tasks, genes, gestures, grades and predictions are written down before the measured run;
   a change after that is a deviation, with its date and reason, shown with the results.
2. **Each tool gets its best documented route for the size.** Vitessce: `optimize_adata()` with the layout its
   documentation recommends, chunked Zarr, a static server; cellxgene as released; ShinyCell with its H5 option;
   iSEE as the Bioconductor release builds it; CerebroNexus with the H5 backend. The build script of every tool is
   stored and named. A developer of any of the tools may read their tool's script before the run; a change shown to
   be better documented practice is made for the whole run, not for one task.
3. **Same input, same gestures, same clock** for every tool.
4. **Predictions are written down** before the run, and a prediction that fails is reported with the others.
5. **Everything is reported**, whoever is fastest, including the tasks where CerebroNexus is expected to lose.

Limits stated in advance: one machine, one operating system, one GPU. `t_ready` compares a static file server
(Vitessce) with application servers. Many visitors at once is not measured: a static server serves any number of
visitors from files, while CerebroNexus runs one R process per application and keeps the data in it, so hosting a
static page costs less than hosting a Shiny application, and this study does not measure it. **CerebroNexus is
developed by the authors of this comparison and was changed with these measurements in view; the other tools run
as released.**
