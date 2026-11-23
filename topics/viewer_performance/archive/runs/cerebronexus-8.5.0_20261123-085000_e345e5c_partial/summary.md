# Viewer performance: CerebroNexus 8.5.0

- Run: `cerebronexus-8.5.0_20261123-085000_e345e5c_partial`
- Revision: e345e5c1a48b2d8b06229a02f1de7079f17f1ae5 (`e345e5c1a48b`)
- Rounds: 3; sessions: 9, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.4.10_20261123-085000_c5eb18a_partial` (this run is the candidate), session by session in turn
- Host before the sessions: median 3.5 % CPU, at most 4.7 %; waited 1 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| overview | cold | 1m | ok | 81 | - | 75-88 | 596 | 81 | <0.1 | 0 | 500 | 885 |  |
| overview | first_start | 1m | ok | 4,032 | 4,032 | 3,974-4,277 | 12,561 | 6,199 | <0.1 | 447 | 989 | 951 |  |
| overview | first_plot | 1m | ok | 2,659 | 2,659 | 2,549-2,728 | 10,978 | 7,543 | <0.1 | 666 | 876 | 950 |  |
| overview.colour_by | action | 1m | ok | 12 | - | 7-125 | 165 | 0 | <0.1 | 0 | 510 | 888 | sample |
| overview.zoom | action | 1m | ok | 7 | - | 7-16 | 0 | 0 | <0.1 | 0 | 465 | 849 | in |
| overview.lasso | action | 1m | ok | 300 | - | 94-307 | 343 | 0 | 0.2 | 0 | 471 | 877 | middle 40% |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 9 | 996 | 960 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,660 | ok |
| 1m | cell_names | 3,450 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 40 | ok |
| 1m | gene_row_repeat | 40 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 630 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 530 | ok |
| 1m | linked_bundle_json | 4,550 | ok |

