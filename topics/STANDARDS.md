# Standards for the topics

The rules every topic follows, so that a revision, an entry point or a result is always found in the same place.
[`README.md`](README.md) lists the topics; `tests/test-layout.R` and `tests/test-pin.R` check these rules.

## 1. Layout

```
topics/<topic>/
  README.md      title, then the five lines below, then whatever the topic needs to say
  run.sh         the one entry point: `bash topics/<topic>/run.sh help` lists its steps
  scripts/       the code (a topic may name it `standard/`; the measurement harnesses do)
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
`tool_comparison`). Details of each harness are in the topic's `PROTOCOL.md` or README; the earlier Viewer harness is
described in [`viewer_performance/archive/STANDARD-blackbox-v10.md`](viewer_performance/archive/STANDARD-blackbox-v10.md).

| Rule | What it means |
|---|---|
| One revision, installed from `git archive` | only committed code is measured; the run record names the commit |
| A fresh process per measurement | nothing cached in the process; caches that live in files are isolated per run |
| Candidate and baseline in one run, in turns | which goes first alternates with round and scenario |
| At least 5 rounds to claim a difference | with 3 against 3 no outcome can reach p ≤ 0.05 |
| The decision rule | exact two-sided rank-sum test over the rounds, p ≤ 0.05, **and** a difference of medians above a floor |
| The machine is idle | each session waits for the machine to be quiet; the check is in the record |
| Noise is measured once per machine | the same revision against itself; nothing smaller than that is a result |
| Faster paths are checked for equivalence | a path that reuses or rewrites a file gets a check that it gives the same data |
| The run record | revision, machine, fixtures with checksums, every observation, a summary, the problems |
| Smoke runs are marked | fixtures made with `--scale` say so in the record; never a result |

## 5. Figures

Figures follow the Genome Biology rules (85 or 170 mm wide, at most 225 mm tall, Arial, 7 pt text, vector PDF with
embedded fonts, a 300 dpi raster only inside a panel) and are checked by `interface_figures/scripts/check_figures.R`.
`targets::tar_make()` redraws the figures whose inputs are committed; the others are drawn by their `run.sh`.
