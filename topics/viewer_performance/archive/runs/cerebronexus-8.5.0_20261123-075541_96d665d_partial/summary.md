# Viewer performance: CerebroNexus 8.5.0

- Run: `cerebronexus-8.5.0_20261123-075541_96d665d_partial`
- Revision: 96d665d379c5eb697f1eb2ef17391c0a0e3850e4 (`96d665d379c5`)
- Rounds: 3; sessions: 9, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.4.10_20261123-075541_c5eb18a_partial` (this run is the candidate), session by session in turn
- Host before the sessions: median 3.7 % CPU, at most 7.0 %; waited 1 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| overview | cold | 1m | ok | 79 | - | 79-251 | 2,838 | 1,648 | <0.1 | 0 | 493 | 903 |  |
| overview | first_start | 1m | ok | 4,007 | 3,897 | 3,923-4,104 | 12,642 | 6,196 | <0.1 | 594 | 983 | 937 |  |
| overview | first_plot | 1m | ok | 2,881 | 2,725 | 2,725-2,911 | 11,010 | 7,668 | <0.1 | 521 | 875 | 955 |  |
| overview.colour_by | action | 1m | ok | 8 | - | 7-8 | 1,744 | 924 | <0.1 | 0 | 465 | 903 | sample |
| overview.zoom | action | 1m | ok | 128 | - | 123-128 | 0 | 0 | <0.1 | 0 | 464 | 867 | in |
| overview.lasso | action | 1m | ok | 300 | - | 287-324 | 1,105 | 252 | 0.2 | 0 | 479 | 875 | middle 40% |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 9 | 989 | 962 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,810 | ok |
| 1m | cell_names | 3,520 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 50 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 610 | ok |
| 1m | cells_10pct_genes_12 | 260 | ok |
| 1m | linked_bundle_build | 530 | ok |
| 1m | linked_bundle_json | 4,500 | ok |

