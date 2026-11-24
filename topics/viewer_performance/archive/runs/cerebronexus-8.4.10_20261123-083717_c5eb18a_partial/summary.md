# Viewer performance: CerebroNexus 8.4.10

- Run: `cerebronexus-8.4.10_20261123-083717_c5eb18a_partial`
- Revision: c5eb18a9b (`c5eb18a9b7b1`)
- Rounds: 3; sessions: 9, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.5.0_20261123-083717_887be74_partial` (this run is the baseline), session by session in turn
- Host before the sessions: median 4.5 % CPU, at most 5.5 %; waited 1 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| overview | cold | 1m | ok | 77 | - | 76-78 | 3,166 | 1,831 | <0.1 | 0 | 499 | 896 |  |
| overview | first_start | 1m | ok | 4,085 | 4,085 | 3,969-4,130 | 12,724 | 6,323 | <0.1 | 481 | 993 | 929 |  |
| overview | first_plot | 1m | ok | 2,722 | 2,722 | 2,624-2,756 | 11,173 | 7,608 | <0.1 | 443 | 879 | 943 |  |
| overview.colour_by | action | 1m | ok | 8 | - | 8-10 | 164 | 0 | <0.1 | 0 | 464 | 895 | sample |
| overview.zoom | action | 1m | ok | 6 | - | 6-12 | 1,691 | 940 | <0.1 | 0 | 464 | 884 | in |
| overview.lasso | action | 1m | ok | 291 | - | 262-301 | 2,269 | 1,359 | 0.2 | 0 | 478 | 874 | middle 40% |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 9 | 995 | 952 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,660 | ok |
| 1m | cell_names | 3,450 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 70 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 610 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 530 | ok |
| 1m | linked_bundle_json | 4,610 | ok |

