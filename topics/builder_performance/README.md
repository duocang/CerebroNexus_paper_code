# Builder performance

- **Version**: `--ref`
- **Platform**: Windows
- **Run**: `bash topics/builder_performance/run.sh help`
- **Results**: `results/builder/<run>/`, `results/h5_writer/<run>/` (a new run writes a new folder; earlier runs are in Git history)
- **Figures**: none

Measures what the CerebroNexus Builder's own functions cost: an edit in the Configure page, importing a source
file, a Build with the matrix embedded or in an H5 sidecar, a Build after a change of the configuration only, and
the scripted H5 export. It exists for the Builder optimisations (`perf/builder-edit-latency`,
`perf/builder-load-export`), whose numbers had no protocol behind them. Each run is saved under [`results/`](results);
[`scripts/compare.R`](scripts/compare.R) compares two. How it measures is in [PROTOCOL.md](PROTOCOL.md).

## Before you start

- R (packages `processx`, `ps`, `jsonlite`, `Matrix`, `Seurat`, `testthat`, `rhdf5`, `HDF5Array`, `qs2`, `withr`) and
  Git; Windows or Linux. Close other work: a session waits until the whole machine is below 15 % CPU.
- The CerebroNexus checkout, `--cerebro-repo DIR` or `CEREBRONEXUS_REPO` (required, no default). Only committed
  code is measured: each revision is installed from `git archive`.
- The fixtures, made once per machine (about 5 GB, a few minutes), from the root of this repository:

  ```bash
  Rscript topics/builder_performance/scripts/fixtures.R --out ../data/builder-perf
  ```

  | Fixture | Used by | Size |
  |---|---|---|
  | `meta60.rds` | `edit` | 20 000 cells, 63 metadata columns |
  | `meta_import.rds` | `import` | 200 000 cells, 63 metadata columns, one with 80 000 distinct values |
  | `cells100k.rds` | `build_embedded`, `build_h5`, `export_h5` | 100 000 cells, 198 M non-zero values |

  `--scale 0.01` makes a tiny set to see the harness run; a run on it says so and must not be used as a result.

## Measure one revision

```bash
Rscript topics/builder_performance/scripts/run.R --fixtures ../data/builder-perf
```

| Option | Meaning |
|---|---|
| `--fixtures DIR` | required; where `fixtures.R` wrote the files |
| `--ref REF` | the revision to measure (required, no default; `--candidate` is the old name) |
| `--baseline REF` | a second revision, measured in the same run with the sessions of the two taking turns |
| `--cerebro-repo DIR` | the CerebroNexus checkout (or `CEREBRONEXUS_REPO`; required) |
| `--rounds N` | default 5; with fewer than 4, `compare.R` cannot call anything slower or faster |
| `--scenarios a,b` | only these scenarios; the folder name ends in `_partial` |
| `--no-checks` | skip the equivalence checks |

Scenarios: `edit`, `import`, `build_embedded`, `build_h5`, `export_h5` ([`scripts/scenarios.tsv`](scripts/scenarios.tsv)).
A session that fails is retried by hand, not by the harness: it is a problem in the summary.

## Measure a change

```bash
Rscript topics/builder_performance/scripts/run.R --fixtures ../data/builder-perf --ref perf/builder-load-export --baseline master
Rscript topics/builder_performance/scripts/compare.R <baseline run> <candidate run>
```

`perf/builder-edit-latency` is measured the same way: it changes the `edit` scenario, the others should not move.
Which scenario each branch is expected to move is in `scenarios.tsv` (`branch_change`).

Once per machine, measure a revision against itself (`--ref master --baseline master`; the second folder
ends in `_base`): what `compare.R` reports for that pair is the noise, and nothing smaller can be claimed.

## Results

```
results/cerebronexus-<version>_<YYYYMMDD-HHMMSS>_<sha7>[_base][_partial]/
  summary.md   read this first: every scenario, the equivalence checks, the problems
  scenarios.tsv, raw.tsv, checks.tsv, schedule.tsv, manifest.tsv
```

Commit the run folder.

## Other commands

```bash
Rscript -e 'testthat::test_dir("topics/builder_performance/tests")'   # unit tests
```

## H5 writer

The writer of the H5 file for a matrix too large to read into R: the streaming writer of the current package
(`.h5adStreamWriteTENx`, `R/h5ad_stream.R`), which turns a cell-major 10x or h5ad matrix into the gene-major TENx file
the Viewer reads. Two revisions are measured in turns on the same source. It is a harness of its own and does not use
the retired benchmark's runner or settings.

```bash
bash topics/builder_performance/run.sh h5-writer --cerebro-repo ../CerebroNexus --ref integration/8.4.1 --baseline 1c77c35be   --source ../data/large-examples-857/1m/source/1M_neurons_filtered_gene_bc_matrices_h5.h5   --rounds 5 --workers 4
```

| Option | Meaning |
|---|---|
| `--cerebro-repo` | a CerebroNexus checkout; each revision is installed from `git archive` of its commit (committed code only) into the shared revision cache (`<cache>/lib/<sha12>`) |
| `--ref`, `--baseline` | the two revisions (any ref); the same ref twice measures the noise |
| `--source`, `--group` | the cell-major 10x HDF5 file and its group (`mm10` for the 10x 1.3 M neurons file) |
| `--rounds` | rounds; at least 5, or no outcome can be resolved |
| `--workers` | R processes of the writer (`cerebro.h5ad_stream_workers`) |
| `--work` | where the H5 files are written (each is deleted after its measurement) |

Every measurement is a fresh R process (`scripts/h5_writer/measure.R`) that writes the gene-major H5 file at gzip
level 1 (`write_s`, `file_bytes`), then reads 20 fixed genes through HDF5Array as the Viewer does, twice
(`read_genes_s`, `read_genes_again_s`), and 12 more genes for 100,000 fixed random cells (`read_subset_s`); the file
was just written, so these are warm-cache reads. The revision that goes first alternates with the round. Before each
measurement the machine has to be idle (total CPU under 15 % over 3 s, at most 120 s of waiting; both recorded). The
two files of round 1 are compared value by value: a faster writer has to write the same file. Outcome per metric
(`../STANDARDS.md`): the exact two-sided rank-sum test over the rounds, p <= 0.05, and a difference of medians above
3 % and 15 ms.

Results go to a new folder under `results/h5_writer/` (`manifest.tsv`, `raw.tsv`, `checks.tsv`, `summary.md`, a log
per measurement). A smoke run on synthetic data (`Rscript topics/expression_backends/scripts/make_smoke_source.R
smoke.h5`, then `--source smoke.h5 --rounds 1`) is never a result.
