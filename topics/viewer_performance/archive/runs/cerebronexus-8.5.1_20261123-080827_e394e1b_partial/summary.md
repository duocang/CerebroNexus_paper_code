# Viewer performance: CerebroNexus 8.5.1

- Run: `cerebronexus-8.5.1_20261123-080827_e394e1b_partial`
- Revision: e394e1b1a8cad2b45d663fed9d09eafa53167bb5 (`e394e1b1a8ca`)
- Rounds: 3; sessions: 9, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.4.10_20261123-080827_c5eb18a_partial` (this run is the candidate), session by session in turn
- Host before the sessions: median 5.4 % CPU, at most 9.8 %; waited 1 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| overview | cold | 1m | ok | 75 | - | 74-78 | 1,728 | 537 | <0.1 | 0 | 500 | 906 |  |
| overview | first_start | 1m | ok | 3,533 | 3,533 | 3,208-4,113 | 15,119 | 10,530 | <0.1 | 560 | 983 | 939 |  |
| overview | first_plot | 1m | ok | 2,701 | 2,616 | 2,598-2,934 | 11,113 | 7,577 | <0.1 | 656 | 875 | 926 |  |
| overview.colour_by | action | 1m | ok | 114 | - | 100-125 | 1,814 | 1,024 | <0.1 | 0 | 515 | 898 | sample |
| overview.zoom | action | 1m | ok | 143 | - | 130-148 | 0 | 0 | <0.1 | 0 | 456 | 867 | in |
| overview.lasso | action | 1m | ok | 313 | - | 274-328 | 2,662 | 1,772 | 0.2 | 0 | 471 | 884 | middle 40% |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 9 | 989 | 964 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,770 | ok |
| 1m | cell_names | 3,530 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 630 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 560 | ok |
| 1m | linked_bundle_json | 4,680 | ok |

