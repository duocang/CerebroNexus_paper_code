# Standards for the topics

The rules every topic follows, so that a revision, an entry point or a result is always found in the same place.
[`README.md`](README.md) lists the topics.

## 1. Layout

```
topics/
  README.md  STANDARDS.md   the index, these rules
  _shared/     code more than one topic uses: revision.R / revision.sh / revision.py (resolve --ref, check the
               worktree, install, assert the loaded version), measure/ (statistics, idle gate, canary, machine facts),
               runrecord.py (manifest and idle gate in Python), figure.R (the figure rules as constants, theme,
               writer), check_figures.R (checks the figures against the rules), harness.tsv + other_topics.tsv + results.R +
               check_results.R (contracts, fingerprints and the results each suite may keep), tests/
  <topic>/
    README.md      title, then the five lines below, then whatever the topic needs to say
    run.sh         the one entry point: `bash topics/<topic>/run.sh help` lists its steps
    scripts/       the code
    results/       result tables and run records that are committed; a new run writes here
    figures/       the figures drawn from results/ (figures/qa/: the SVG twins and tables the check reads)
    tests/         unit tests of the harness, where it has them
```

Every README opens with these five lines under the title:

```
- **Version**: --ref | --ref (several: `--baseline B` / `--versions A B`) | frozen <commit>
- **Platform**: where it runs
- **Run**: `bash topics/<topic>/run.sh help`
- **Results**: `results/...`
- **Figures**: `figures/` | none
```

Large or machine-specific things (raw logs, work folders, downloaded data, environments) are not committed; large
inputs live in `../data/` next to this repository (`large-examples-857`, `tool-comparison`). Earlier results are not
kept beside the current ones: they are in Git history.

### Result folders

A topic that measures again and again (`viewer_performance`, `builder_performance`, `app_export`, `tool_comparison`,
`builder_validation`) writes every run to a new folder and never overwrites one:

```
results/[<suite>/]<YYYYMMDD-HHMMSS>_<version>_<sha7>[_base|_dirty|_partial]
```

`_base` is a noise run (the same revision against itself), `_dirty` a run allowed with `--allow-dirty`, `_partial` a
run that was cut short and is not a result (ignored by Git). A run of two revisions side by side writes one folder per
revision with the same start time (the pages suite) or one folder for all of them (the spatial suite). The figure
scripts read only the current result set of a suite (section 4, **Contracts**).

A topic of screenshots and one-off figures (`interface_figures`, `tcell_clone_tracking`, `builder_formats`) keeps one
current `results/` with a `manifest.tsv` naming the version and the full commit it was made with.

## 2. Version

- **`--ref`** (every topic but one): there is no default revision. A measuring step is given
  `--ref <branch|tag|sha>`; it is resolved once to a 40-character commit, which is installed from `git archive` into
  its own library (`<cache>/lib/<sha12>`, with a `CNX_STAMP` naming the commit and the version). Only committed code is
  measured.
- **One commit per batch**: `run_all.sh --ref REF topic ...` resolves `REF` once and passes the commit to every topic
  (`CNX_RESOLVED_SHA`), so a branch that moves during the run does not split it.
- **Uncommitted changes**: when `REF` is a local branch checked out in a worktree (`git worktree list --porcelain`),
  uncommitted changes in that worktree stop the run; `--allow-dirty` lets it go on and marks the run `_dirty`.
- **The loaded version is checked**: every R process that loads CerebroNexus calls `assert_cerebronexus()` first; it
  stops when the loaded package is not the resolved commit and version.
- **Several revisions**: a comparison names each one (`--ref A --baseline B`, `--versions A B`). When an older
  revision cannot read the data of a newer one, each is given data prepared with itself, not merged tables.
- **frozen**: the topic can only run on one older commit (`expression_backends`: BPCells was removed afterwards). It
  keeps its own `cerebronexus.lock`, says `frozen <commit>` on its Version line, and is not rerun. It is the only
  topic with a lock file.
- Every run records the commit it used.

## 3. Entry point

`run.sh` is bash (Git Bash or WSL). It only calls the topic's own scripts; the logic stays in `scripts/`. Without a
step, or with `help`, it prints its steps. Arguments after the step go to the script.

## 4. Rules for measurements

These apply to the topics that time something (`viewer_performance`, `builder_performance`, `app_export`,
`tool_comparison`). The code every one of them uses is in `_shared/measure` (R) and `_shared/runrecord.py` (Python);
the details of each harness are in the topic's `PROTOCOL.md` or README.

| Rule | How it is kept |
|---|---|
| One revision, installed from `git archive` | only committed code is measured; the manifest names the commit |
| A fresh process per measurement | nothing cached in the process; caches that live in files are isolated per run |
| Candidate and baseline in one run, in turns | which goes first rotates with the round and the scenario |
| At least 5 rounds (the default of every harness) | with 3 against 3 no outcome can reach p ≤ 0.05; fewer says `too few rounds` |
| The decision rule: `decide()` in `_shared/measure/lib.R` | exact two-sided rank-sum test over the rounds, p ≤ 0.05, **and** a difference of medians above a floor (3 % of the baseline's median, and the clock's resolution: 15 ms, one frame for the Viewer) |
| The machine is idle | each session waits for the whole machine below 15 % CPU; sessions that started anyway are counted in the manifest |
| Noise is measured once per machine | the same revision against itself (`--ref X --baseline X`, `--versions X X`); nothing smaller is a result |
| Faster paths are checked for equivalence | a path that reuses or rewrites a file gets a check that it gives the same data (`builder_performance`) |
| The run record | `manifest.tsv` (contract, revision, machine, fixtures with checksums, harness commit, canary, busy sessions), `raw.tsv` (every observation), `summary.md` (the verdicts and the problems) |
| One harness per set of results | the contract and fingerprint of `_shared/harness.tsv`, checked by `_shared/check_results.R` (below) |
| Smoke runs are marked | fixtures made with `--scale`, partial runs (`_partial`) say so; never a result |

`tool_comparison` compares different programs, so it keeps the medians and ranges of its five repeats and draws no
test between tools; its idle gate and manifest are the same.

### Contracts: one harness, one set of results

A number is only comparable to another measured by the same code. Each measuring suite is a row of
[`_shared/harness.tsv`](_shared/harness.tsv): its results folder, its **contract** (a name its harness writes into
every manifest) and the **fingerprint** of its measuring code, line ends read as LF. The measuring code is wide on
purpose: the suite's whole folder (`DIR/**`, so a file added there counts at once) without its figure and comparison
scripts, its `run.sh`, and the shared code every suite runs on (`_shared/revision.*`, `runrecord.py`, `measure/`).
Every other topic is listed in [`_shared/other_topics.tsv`](_shared/other_topics.tsv) as `frozen` or as keeping
`no measurements`. `_shared/check_results.R` enforces five rules; `redraw_figures.sh` runs it first and the tests run it on the
repository (`_shared/tests/test-results.R`), so a broken rule stops both:

| Rule | What fails |
|---|---|
| The measuring code of a contract does not change | files that no longer give the fingerprint. If the change alters what is measured (a metric, a clock, an action, the capture, the plan), the suite gets a **new contract** in its harness and in `harness.tsv`, and is measured again; if not (a comment, a message), the new fingerprint goes into `harness.tsv`. Changing a figure or comparison function that lives in a measuring file is the second case. |
| Only results of the current contract | a run folder whose manifest names another contract, or none. It is removed (Git history keeps it) or measured again. |
| One result set per suite | earlier result sets beside the newest (a `--baseline` run's folders share one start time); one noise set (`_base`, `_noise`) may stay beside it. |
| The harness says its contract | a contract in `harness.tsv` that none of the suite's files names. |
| Every topic is accounted for | a topic folder in neither file, or in both; a topic of `no measurements` whose results hold a timing table (`*timing*`, `*benchmark*`, `*perf*`). Durations such a topic records while it runs are diagnostics, never reported as performance. |

What follows from them:

- **Revisions are compared within one run**, never across runs: `--ref B --baseline A` (pages), `--versions A B`
  (spatial). A figure that shows several revisions draws one such run, and `compare.R` refuses runs of different
  contracts. A newer CerebroNexus is compared with an older one by measuring both again, together, with the
  current harness; each reads data prepared by itself when the formats differ (section 2).
- **A measure must start at the same event in every revision.** Where a revision moves work across the start of the
  clock (8.0.0 answers its first request only after reading the data, 8.5 at once), the figure and the comparison
  use the measure that does not move (the Viewer start rows: from the launch of R), and a visit whose start differs
  between revisions (the Viewer's `initial` visit) is recorded but neither drawn nor compared.
- **Below the clock's resolution nothing is claimed**: a difference under one frame is never `slower` or `faster`,
  and a median below one frame is drawn open.
- A suite without results of its contract has no figure: `redraw_figures.sh` draws the others and ends with status 3
  naming what is missing. `frozen` topics (`expression_backends`) are not measured again and say so on their
  Version line.

## 5. Figures

Figures follow the Genome Biology rules (85 or 170 mm wide, at most 225 mm tall, Arial, 7 pt text, vector PDF with
embedded fonts, a 300 dpi raster only inside a panel). They are drawn with `_shared/figure.R` and checked by
`_shared/check_figures.R`, which fails on a wrong size, a font that is not Arial or not embedded, a Type 3 font, text
under 6 pt, a line under 0.25 pt, or a screenshot under 300 ppi. `bash redraw_figures.sh` (repository root) redraws
every figure from the committed results and checks it; each topic's `run.sh figures` (or `redraw`) does the same for one.

Every figure has the same look; the constants and `theme_clean()` are in `_shared/figure.R`, so a colour or a rule
is changed in one place.

| | Rule |
|---|---|
| Accent | CerebroNexus, or its newest revision, is the one warm colour (`ACCENT`, vermilion); a second variant of it (embedded storage, with login) is a lighter tint drawn dashed or open (`ACCENT_LIGHT`) |
| Other viewers | cool colour-blind-safe colours (`TOOL_COLS`, Paul Tol muted), each with its own shape, so a figure also reads in grey |
| Revisions | the newest in the accent, earlier ones in greys from light (oldest) to darker (`revision_cols()`) |
| Outcomes | one colour each in every figure (`STATUS`): pass green, explicit error or refusal sky blue, manual orange, fail wine, recorded only light grey, absent pale grey |
| Heat maps | one hue, dark = better (`SEQ_BLUES`); a rank is scaled within its group; text white on the dark half, black on the light half |
| Biology | colours that encode biology (cell states, sites, clusters) keep their own palette |
| Axes | no ticks; light grid lines on the value axis only (`GRID`), no axis line there; the other axis keeps its baseline; tick labels dark grey |
| Titles | the measure is named above the panel, left-aligned, in bold (`labs(title = ...)`), not along a turned axis title; panel letters 8 pt bold at the top left |
| Reference lines | light grey, dashed (`LIMIT`), named at their end or in the panel title |
| Long lists | every other group of rows on a light band (`BAND`) instead of separator lines |
| Legends | glyphs with short labels only, inside the figure; none for a single series; what a dot, a line or a range means goes in the figure legend of the manuscript, not into the figure |
| Broken axes | a gap with a `//` mark, and no line across it |
