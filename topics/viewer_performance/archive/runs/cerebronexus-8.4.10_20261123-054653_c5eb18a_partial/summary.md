# Viewer performance: CerebroNexus 8.4.10

- Run: `cerebronexus-8.4.10_20261123-054653_c5eb18a_partial`
- Revision: c5eb18a9b (`c5eb18a9b7b1`)
- Rounds: 7; sessions: 84, failed twice: 0
- Datasets: 1m
- Machine: NUIOI; Microsoft Windows 11 专业版 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.5.1_20261123-054653_67cf7e8_partial` (this run is the baseline), session by session in turn
- Host before the sessions: median 3.6 % CPU, at most 12.7 %; waited 12 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| loadData | initial | 1m | ok | 1,606 | - | 61-2,071 | 10,564 | 8,908 | <0.1 | 525 | 719 | 714 |  |
| loadData.switch | action | 1m | ok | 533 | - | 480-555 | 3,716 | 2,594 | <0.1 | 521 | 748 | 743 | Demo dataset |
| loadData.switch_back | action | 1m | ok | 535 | - | 506-1,243 | 1,378 | 200 | <0.1 | 510 | 712 | 764 | Second dataset |
| overview | cold | 1m | ok | 79 | - | 75-83 | 2,547 | 1,314 | <0.1 | 0 | 502 | 897 |  |
| overview | first_start | 1m | ok | 4,003 | 3,843 | 3,427-4,225 | 12,571 | 6,637 | <0.1 | 582 | 1,003 | 938 |  |
| overview | first_plot | 1m | ok | 2,842 | 2,705 | 2,596-3,071 | 11,051 | 8,019 | <0.1 | 494 | 880 | 935 |  |
| overview.colour_by | action | 1m | ok | 8 | - | 7-15 | 86 | 0 | <0.1 | 0 | 464 | 901 | sample |
| overview.zoom | action | 1m | ok | 127 | - | 124-145 | 0 | 0 | <0.1 | 0 | 464 | 884 | in |
| overview.lasso | action | 1m | ok | 294 | - | 271-330 | 1,750 | 850 | 0.2 | 0 | 478 | 933 | middle 40% |
| coordinated_views | cold | 1m | ok | 663 | - | 652-732 | 1,202 | 370 | <0.1 | 0 | 513 | 932 |  |
| coordinated_views | tour | 1m | ok | 667 | - | 628-671 | - | - | <0.1 | 0 | 509 | 830 |  |
| coordinated_views.colour_by | action | 1m | ok | 7 | - | 7-12 | 868 | 98 | <0.1 | 0 | 443 | 962 | sample |
| groups | cold | 1m | ok | 235 | - | 166-255 | 753 | 539 | <0.1 | 0 | 476 | 700 |  |
| groups | tour | 1m | ok | 208 | - | 147-234 | - | - | <0.1 | 0 | 473 | 828 |  |
| groups.group | action | 1m | ok | 111 | - | 91-128 | 953 | 168 | <0.1 | 0 | 494 | 700 | seurat_clusters |
| groups.plot_type | action | 1m | ok | 125 | - | 107-131 | 1,868 | 1,230 | <0.1 | 0 | 492 | 696 | Sankey plot |
| groups.percent | action | 1m | ok | 192 | - | 111-227 | 2,995 | 2,396 | <0.1 | 0 | 437 | 564 | on |
| geneExpression | cold | 1m | ok | 333 | - | 189-387 | 3,241 | 1,860 | <0.1 | 0 | 489 | 937 |  |
| geneExpression | tour | 1m | ok | 153 | - | 139-168 | - | - | <0.1 | 0 | 482 | 939 |  |
| geneExpression.gene | action | 1m | ok | 612 | - | 337-662 | 555 | 0 | 5.5 | 0 | 575 | 1,091 | 0610007P14Rik |
| geneExpression.genes12 | action | 1m | ok | 711 | - | 648-743 | 440 | 0 | 10.5 | 0 | 679 | 1,108 | 0610007P14Rik 0610009B22Rik 0610009L18Rik 0610009O20Rik 0610010F05Rik 0610010K14Rik 0610011F06Rik 0610012D04Rik 0610012G03Rik 0610025J13Rik 0610030E20Rik 0610031O16Rik |
| trajectory | cold | 1m | ok | 147 | - | 145-379 | 799 | 19 | <0.1 | 0 | 645 | 1,026 |  |
| trajectory | tour | 1m | ok | 159 | - | 147-181 | - | - | <0.1 | 0 | 524 | 1,105 |  |
| trajectory.colour_by | action | 1m | ok | 13 | - | 8-241 | 297 | 0 | <0.1 | 0 | 644 | 1,094 | state |
| color_management | cold | 1m | ok | 230 | - | 179-277 | 311 | 330 | <0.1 | 0 | 452 | 685 |  |
| color_management | tour | 1m | ok | 113 | - | 106-123 | - | - | <0.1 | 0 | 524 | 1,102 |  |
| geneIdConversion | cold | 1m | ok | 270 | - | 171-281 | 383 | 309 | 0.3 | 0 | 459 | 714 |  |
| geneIdConversion | tour | 1m | ok | 129 | - | 123-134 | - | - | 0.3 | 0 | 462 | 1,070 |  |
| about | cold | 1m | ok | 132 | - | 112-137 | 1,475 | 560 | <0.1 | 0 | 446 | 692 |  |
| about | tour | 1m | ok | 129 | - | 115-155 | - | - | <0.1 | 0 | 458 | 1,031 |  |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 84 | 1,031 | 1,165 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,670 | ok |
| 1m | cell_names | 3,490 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 30 | ok |
| 1m | mean_expression_12 | 610 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 530 | ok |
| 1m | linked_bundle_json | 4,550 | ok |

