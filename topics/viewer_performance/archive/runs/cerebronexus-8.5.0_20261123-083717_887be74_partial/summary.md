# Viewer performance: CerebroNexus 8.5.0

- Run: `cerebronexus-8.5.0_20261123-083717_887be74_partial`
- Revision: 887be74c6e926ea349eb289df50decb1c50ab3ac (`887be74c6e92`)
- Rounds: 3; sessions: 9, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.4.10_20261123-083717_c5eb18a_partial` (this run is the candidate), session by session in turn
- Host before the sessions: median 3.3 % CPU, at most 8.7 %; waited 1 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| overview | cold | 1m | ok | 78 | - | 76-87 | 655 | 320 | <0.1 | 0 | 500 | 896 |  |
| overview | first_start | 1m | ok | 4,160 | 4,160 | 3,627-4,213 | 12,869 | 6,338 | <0.1 | 616 | 984 | 918 |  |
| overview | first_plot | 1m | ok | 2,510 | 2,510 | 2,442-2,840 | 11,051 | 7,451 | <0.1 | 592 | 877 | 966 |  |
| overview.colour_by | action | 1m | ok | 13 | - | 7-16 | 121 | 0 | <0.1 | 0 | 515 | 900 | sample |
| overview.zoom | action | 1m | ok | 7 | - | 7-8 | 0 | 0 | <0.1 | 0 | 456 | 868 | in |
| overview.lasso | action | 1m | ok | 296 | - | 279-302 | 259 | 2,162 | 0.2 | 0 | 471 | 894 | middle 40% |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 9 | 989 | 1,029 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,690 | ok |
| 1m | cell_names | 3,530 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 610 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 520 | ok |
| 1m | linked_bundle_json | 4,540 | ok |

