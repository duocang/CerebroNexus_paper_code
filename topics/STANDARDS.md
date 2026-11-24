# Standards for the topics

The rules every topic follows, so that a revision, an entry point or a result is always found in the same place.
[`README.md`](README.md) lists the topics; `tests/test-layout.R` and `tests/test-pin.R` check these rules.

## 1. Layout

```
topics/
  README.md  STANDARDS.md  cerebronexus.pin     the index, these rules, the one revision
  _shared/     code more than one topic uses: pin.R / pin.sh / pin.py (read the pin), measure/ (statistics, idle gate,
               canary, machine facts), runrecord.py (manifest and idle gate in Python), figure.R (the figure rules as
               constants, theme, writer), check_figures.R (checks the figures against the rules), tests/
  tests/       the layout and the pin
  <topic>/
    README.md      title, then the five lines below, then whatever the topic needs to say
    run.sh         the one entry point: `bash topics/<topic>/run.sh help` lists its steps
    scripts/       the code (the measurement harnesses call it `standard/`)
    results/       result tables and run records that are committed; a new run writes here
    figures/       the figures drawn from results/
    archive/       earlier results and anything superseded; never read by a script
```

Every README opens with these five lines under the title:

```
- **Version**: pin | pin (several: `--versions A B`) | frozen <commit>
- **Platform**: where it runs
- **Run**: `bash topics/<topic>/run.sh help`
- **Results**: `results/`
- **Figures**: `figures/` | none
```

Large or machine-specific things (raw logs, work folders, downloaded data, environments) are not committed. A run
that was cut short is marked `_partial` in its name and is not a result.

## 2. Version

- **pin** (the default): the topic measures, installs or captures the one revision in
  [`cerebronexus.pin`](cerebronexus.pin) (`commit` is what is used; `ref` and `version` are for people). To move the
  paper to another CerebroNexus, change the pin and run the topics again; nothing else names a version.
- **pin, several**: a comparison (`viewer_performance`) names each revision on the command line, for example
  `--versions master HEAD`; with none named it measures the pin.
- **frozen**: the topic can only run on one older commit (`expression_backends`: BPCells was removed afterwards). It
  keeps its own `cerebronexus.lock`, says `frozen <commit>` on its Version line, and is not rerun on the pin. It is the
  only kind of topic that has a lock file.
- Every run records the commit it used.

## 3. Entry point

`run.sh` is bash (Git Bash or WSL). It only calls the topic's own scripts; the logic stays in `scripts/`. Without a
step, or with `help`, it prints its steps. Arguments after the step go to the script.

## 4. Rules for measurements

These apply to the topics that time something (`viewer_performance`, `builder_performance`, `app_export`,
`tool_comparison`). The code every one of them uses is in `_shared/measure` (R) and `_shared/runrecord.py` (Python);
the details of each harness are in the topic's `PROTOCOL.md` or README, and the earlier Viewer harness is described in
[`viewer_performance/archive/STANDARD-blackbox-v10.md`](viewer_performance/archive/STANDARD-blackbox-v10.md).

| Rule | How it is kept |
|---|---|
| One revision, installed from `git archive` | only committed code is measured; the manifest names the commit |
| A fresh process per measurement | nothing cached in the process; caches that live in files are isolated per run |
| Candidate and baseline in one run, in turns | which goes first rotates with the round and the scenario |
| At least 5 rounds (the default of every harness) | with 3 against 3 no outcome can reach p ≤ 0.05; fewer says `too few rounds` |
| The decision rule: `decide()` in `_shared/measure/lib.R` | exact two-sided rank-sum test over the rounds, p ≤ 0.05, **and** a difference of medians above a floor (3 % of the baseline's median, and the clock's resolution: 15 ms, one frame for the Viewer) |
| The machine is idle | each session waits for the whole machine below 15 % CPU; sessions that started anyway are counted in the manifest |
| Noise is measured once per machine | the same revision against itself (`--candidate X --baseline X`, `--versions X X`); nothing smaller is a result |
| Faster paths are checked for equivalence | a path that reuses or rewrites a file gets a check that it gives the same data (`builder_performance`) |
| The run record | `manifest.tsv` (revision, machine, fixtures with checksums, harness commit, canary, busy sessions), `raw.tsv` (every observation), `summary.md` (the verdicts and the problems) |
| Smoke runs are marked | fixtures made with `--scale`, partial runs (`_partial`) say so; never a result |

`tool_comparison` compares different programs, so it keeps the medians and ranges of its five repeats and draws no
test between tools; its idle gate and manifest are the same.

## 5. Figures

Figures follow the Genome Biology rules (85 or 170 mm wide, at most 225 mm tall, Arial, 7 pt text, vector PDF with
embedded fonts, a 300 dpi raster only inside a panel) and are checked by `_shared/check_figures.R`.
`targets::tar_make()` redraws the figures whose inputs are committed; the others are drawn by their `run.sh`.
