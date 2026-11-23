# Viewer performance: CerebroNexus 8.5.0

- Run: `cerebronexus-8.5.0_20261123-184011_5c941eb_partial`
- Revision: 5c941ebdd1e1e267cb672b14b8e1e4f71e11f5f2 (`5c941ebdd1e1`)
- Rounds: 7; sessions: 21, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 专业版 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.4.10_20261123-184011_c5eb18a_partial` (this run is the candidate), session by session in turn
- Host before the sessions: median 4.3 % CPU, at most 7.4 %; waited 2 s in all

## Problems

- not finished in every round: groups.percent

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| groups | cold | 1m | ok | 175 | - | 163-206 | 507 | 165 | <0.1 | 0 | 484 | 708 |  |
| groups | tour | 1m | ok | 198 | - | 164-287 | - | - | <0.1 | 0 | 481 | 572 |  |
| groups.group | action | 1m | ok | 145 | - | 136-165 | 1,755 | 911 | <0.1 | 0 | 494 | 709 | seurat_clusters |
| groups.plot_type | action | 1m | ok | 9 | - | 8-14 | 0 | 0 | <0.1 | 0 | 490 | 693 | Sankey plot |
| groups.percent | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| trajectory | cold | 1m | ok | 247 | - | 228-403 | 685 | 0 | <0.1 | 0 | 579 | 1,043 |  |
| trajectory | tour | 1m | ok | 435 | - | 223-482 | - | - | <0.1 | 0 | 658 | 938 |  |
| trajectory.colour_by | action | 1m | ok | 8 | - | 7-225 | 207 | 0 | <0.1 | 0 | 450 | 1,145 | state |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 21 | 898 | 1,185 | 0.5 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,720 | ok |
| 1m | cell_names | 3,490 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 620 | ok |
| 1m | cells_10pct_genes_12 | 260 | ok |
| 1m | linked_bundle_build | 530 | ok |
| 1m | linked_bundle_json | 4,610 | ok |

