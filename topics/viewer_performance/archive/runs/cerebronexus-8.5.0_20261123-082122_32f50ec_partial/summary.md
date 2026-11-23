# Viewer performance: CerebroNexus 8.5.0

- Run: `cerebronexus-8.5.0_20261123-082122_32f50ec_partial`
- Revision: 32f50ec9c5af628c9608a5fe027fedd1694d4291 (`32f50ec9c5af`)
- Rounds: 3; sessions: 9, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.4.10_20261123-082122_c5eb18a_partial` (this run is the candidate), session by session in turn
- Host before the sessions: median 3.3 % CPU, at most 4.3 %; waited 1 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| overview | cold | 1m | ok | 79 | - | 75-80 | 1,131 | 45 | <0.1 | 0 | 497 | 904 |  |
| overview | first_start | 1m | ok | 4,168 | 4,052 | 3,972-4,458 | 12,677 | 6,260 | <0.1 | 614 | 984 | 927 |  |
| overview | first_plot | 1m | ok | 2,732 | 2,686 | 2,686-2,937 | 11,081 | 7,606 | <0.1 | 709 | 884 | 917 |  |
| overview.colour_by | action | 1m | ok | 8 | - | 7-42 | 260 | 0 | <0.1 | 0 | 515 | 905 | sample |
| overview.zoom | action | 1m | ok | 154 | - | 132-154 | 0 | 0 | <0.1 | 0 | 465 | 848 | in |
| overview.lasso | action | 1m | ok | 335 | - | 318-358 | 316 | 0 | 0.2 | 0 | 471 | 872 | middle 40% |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 9 | 988 | 944 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,700 | ok |
| 1m | cell_names | 3,470 | ok |
| 1m | metadata | 10 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 10 | ok |
| 1m | mean_expression_12 | 590 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 530 | ok |
| 1m | linked_bundle_json | 4,640 | ok |

