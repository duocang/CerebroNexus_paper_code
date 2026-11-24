# Viewer performance: CerebroNexus 8.4.10

- Run: `cerebronexus-8.4.10_20261123-184011_c5eb18a_partial`
- Revision: c5eb18a9b (`c5eb18a9b7b1`)
- Rounds: 7; sessions: 21, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 专业版 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.5.0_20261123-184011_5c941eb_partial` (this run is the baseline), session by session in turn
- Host before the sessions: median 4.1 % CPU, at most 6.8 %; waited 2 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| groups | cold | 1m | ok | 174 | - | 163-224 | 499 | 565 | <0.1 | 0 | 476 | 704 |  |
| groups | tour | 1m | ok | 197 | - | 142-228 | - | - | <0.1 | 0 | 473 | 574 |  |
| groups.group | action | 1m | ok | 8 | - | 7-174 | 262 | 0 | <0.1 | 0 | 494 | 715 | seurat_clusters |
| groups.plot_type | action | 1m | ok | 8 | - | 8-10 | 2,795 | 2,179 | <0.1 | 0 | 492 | 703 | Sankey plot |
| groups.percent | action | 1m | ok | 165 | - | 143-209 | 0 | 0 | <0.1 | 0 | 437 | 561 | on |
| trajectory | cold | 1m | ok | 242 | - | 234-253 | 2,172 | 694 | <0.1 | 0 | 650 | 1,025 |  |
| trajectory | tour | 1m | ok | 272 | - | 197-462 | - | - | <0.1 | 0 | 652 | 924 |  |
| trajectory.colour_by | action | 1m | ok | 9 | - | 8-263 | 2,006 | 1,071 | <0.1 | 0 | 644 | 1,104 | state |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 21 | 897 | 1,171 | 0.5 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,690 | ok |
| 1m | cell_names | 3,470 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 610 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 540 | ok |
| 1m | linked_bundle_json | 4,630 | ok |

