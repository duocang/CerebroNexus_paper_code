# Viewer performance: CerebroNexus 8.5.1

- Run: `cerebronexus-8.5.1_20261123-054653_67cf7e8_partial`
- Revision: 67cf7e890 (`67cf7e890217`)
- Rounds: 7; sessions: 84, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 专业版 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.4.10_20261123-054653_c5eb18a_partial` (this run is the candidate), session by session in turn
- Host before the sessions: median 3.5 % CPU, at most 9.5 %; waited 10 s in all

## Problems

- not finished in every round: groups.plot_type

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| loadData | initial | 1m | ok | 1,810 | - | 61-1,986 | 10,280 | 8,674 | <0.1 | 523 | 724 | 727 |  |
| loadData.switch | action | 1m | ok | 516 | - | 481-572 | 3,748 | 2,610 | <0.1 | 520 | 753 | 750 | Demo dataset |
| loadData.switch_back | action | 1m | ok | 532 | - | 483-1,250 | 1,385 | 209 | <0.1 | 522 | 718 | 771 | Second dataset |
| overview | cold | 1m | ok | 77 | - | 77-81 | 2,776 | 1,510 | <0.1 | 0 | 497 | 907 |  |
| overview | first_start | 1m | ok | 3,779 | 3,779 | 3,416-4,294 | 12,288 | 6,594 | <0.1 | 652 | 991 | 949 |  |
| overview | first_plot | 1m | ok | 2,640 | 2,383 | 2,383-3,074 | 10,639 | 7,554 | <0.1 | 175 | 873 | 934 |  |
| overview.colour_by | action | 1m | ok | 127 | - | 97-148 | 217 | 0 | <0.1 | 0 | 510 | 901 | sample |
| overview.zoom | action | 1m | ok | 134 | - | 128-158 | 0 | 0 | <0.1 | 0 | 465 | 876 | in |
| overview.lasso | action | 1m | ok | 308 | - | 281-330 | 400 | 0 | 0.2 | 0 | 471 | 886 | middle 40% |
| coordinated_views | cold | 1m | ok | 676 | - | 637-709 | 902 | 0 | <0.1 | 0 | 518 | 928 |  |
| coordinated_views | tour | 1m | ok | 651 | - | 608-675 | - | - | <0.1 | 0 | 516 | 825 |  |
| coordinated_views.colour_by | action | 1m | ok | 7 | - | 7-8 | 195 | 0 | <0.1 | 0 | 451 | 948 | sample |
| groups | cold | 1m | ok | 273 | - | 234-328 | 443 | 127 | <0.1 | 0 | 484 | 715 |  |
| groups | tour | 1m | ok | 291 | - | 269-331 | - | - | <0.1 | 0 | 481 | 831 |  |
| groups.group | action | 1m | ok | 149 | - | 91-158 | 298 | 0 | <0.1 | 0 | 494 | 716 | seurat_clusters |
| groups.plot_type | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| groups.percent | action | 1m | ok | 4 | - | 3-4 | 0 | 0 | <0.1 | 0 | 489 | 692 | on |
| geneExpression | cold | 1m | ok | 183 | - | 169-185 | 2,437 | 925 | <0.1 | 0 | 499 | 935 |  |
| geneExpression | tour | 1m | ok | 155 | - | 142-171 | - | - | <0.1 | 0 | 491 | 918 |  |
| geneExpression.gene | action | 1m | ok | 652 | - | 367-674 | 422 | 0 | 5.5 | 0 | 584 | 1,090 | 0610007P14Rik |
| geneExpression.genes12 | action | 1m | ok | 618 | - | 410-623 | 1,123 | 2,082 | 10.5 | 0 | 717 | 1,122 | 0610007P14Rik 0610009B22Rik 0610009L18Rik 0610009O20Rik 0610010F05Rik 0610010K14Rik 0610011F06Rik 0610012D04Rik 0610012G03Rik 0610025J13Rik 0610030E20Rik 0610031O16Rik |
| trajectory | cold | 1m | ok | 370 | - | 141-424 | 1,496 | 20 | <0.1 | 0 | 551 | 1,035 |  |
| trajectory | tour | 1m | ok | 160 | - | 139-293 | - | - | <0.1 | 0 | 531 | 1,096 |  |
| trajectory.colour_by | action | 1m | ok | 141 | - | 11-259 | 1,225 | 395 | <0.1 | 0 | 514 | 1,110 | state |
| color_management | cold | 1m | ok | 223 | - | 114-229 | 352 | 609 | <0.1 | 0 | 460 | 699 |  |
| color_management | tour | 1m | ok | 112 | - | 100-140 | - | - | <0.1 | 0 | 531 | 1,096 |  |
| geneIdConversion | cold | 1m | ok | 261 | - | 129-325 | 452 | 319 | 0.3 | 0 | 469 | 726 |  |
| geneIdConversion | tour | 1m | ok | 132 | - | 126-138 | - | - | 0.3 | 0 | 474 | 1,076 |  |
| about | cold | 1m | ok | 134 | - | 115-155 | 1,516 | 615 | <0.1 | 0 | 454 | 695 |  |
| about | tour | 1m | ok | 128 | - | 22-143 | - | - | <0.1 | 0 | 467 | 1,015 |  |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 84 | 1,042 | 1,141 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,670 | ok |
| 1m | cell_names | 3,470 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 30 | ok |
| 1m | gene_row_repeat | 50 | ok |
| 1m | gene_block_12 | 10 | ok |
| 1m | mean_expression_12 | 610 | ok |
| 1m | cells_10pct_genes_12 | 260 | ok |
| 1m | linked_bundle_build | 530 | ok |
| 1m | linked_bundle_json | 4,570 | ok |

