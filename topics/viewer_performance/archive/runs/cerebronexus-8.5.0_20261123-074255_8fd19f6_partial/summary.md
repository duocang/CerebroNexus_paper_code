# Viewer performance: CerebroNexus 8.5.0

- Run: `cerebronexus-8.5.0_20261123-074255_8fd19f6_partial`
- Revision: 8fd19f63aa57c2106bf3bb9f66de5ead7eeff48a (`8fd19f63aa57`)
- Rounds: 3; sessions: 9, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.4.10_20261123-074255_c5eb18a_partial` (this run is the candidate), session by session in turn
- Host before the sessions: median 3.9 % CPU, at most 4.9 %; waited 1 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| overview | cold | 1m | ok | 86 | - | 74-101 | 643 | 33 | <0.1 | 0 | 495 | 909 |  |
| overview | first_start | 1m | ok | 3,905 | 3,883 | 3,794-4,112 | 12,489 | 6,225 | <0.1 | 612 | 975 | 898 |  |
| overview | first_plot | 1m | ok | 2,942 | 2,715 | 2,912-2,958 | 10,985 | 7,600 | <0.1 | 581 | 880 | 995 |  |
| overview.colour_by | action | 1m | ok | 119 | - | 96-123 | 819 | 0 | <0.1 | 0 | 508 | 914 | sample |
| overview.zoom | action | 1m | ok | 129 | - | 126-133 | 0 | 0 | <0.1 | 0 | 455 | 877 | in |
| overview.lasso | action | 1m | ok | 305 | - | 297-320 | 3,567 | 2,694 | 0.2 | 0 | 470 | 884 | middle 40% |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 9 | 983 | 1,009 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,720 | ok |
| 1m | cell_names | 3,500 | ok |
| 1m | metadata | 10 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 630 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 530 | ok |
| 1m | linked_bundle_json | 4,530 | ok |

