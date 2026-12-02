# Viewer performance: CerebroNexus 8.5.10

- Run: `20261201-214907_8.5.10_40e939f`
- Revision: v8.5.10 (`40e939f9f467`)
- Rounds: 7; sessions: 140, failed twice: 0
- Datasets: 1m, ren, cosmx, example, demo_trekker
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.38, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Host before the sessions: median 3.5 % CPU, at most 10.3 %; waited 8 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| loadData | initial | 1m | ok | 1,522 | - | 502-1,632 | 4,372 | 2,122 | <0.1 | 533 | 686 | 711 |  |
| loadData.switch | action | 1m | ok | 526 | - | 505-564 | 5,394 | 6,693 | <0.1 | 519 | 627 | 749 | Demo dataset |
| loadData.switch_back | action | 1m | ok | 519 | - | 482-572 | 1,543 | 427 | <0.1 | 524 | 703 | 743 | Second dataset |
| overview | cold | 1m | ok | 79 | - | 72-81 | 3,135 | 2,469 | <0.1 | 0 | 476 | 922 |  |
| overview | first_start | 1m | ok | 3,052 | 2,912 | 2,999-3,144 | 10,504 | 7,024 | <0.1 | 583 | 1,008 | 950 |  |
| overview | first_plot | 1m | ok | 2,093 | 1,922 | 1,922-2,227 | 9,543 | 8,405 | <0.1 | 67 | 961 | 935 |  |
| overview.colour_by | action | 1m | ok | 8 | - | 7-12 | 69 | 338 | <0.1 | 0 | 479 | 874 | sample |
| overview.zoom | action | 1m | ok | 118 | - | 105-127 | 0 | 0 | <0.1 | 0 | 480 | 867 | in |
| overview.lasso | action | 1m | ok | 287 | - | 249-330 | 250 | 0 | 0.2 | 0 | 534 | 983 | middle 40% |
| coordinated_views | cold | 1m | ok | 608 | - | 560-976 | 3,301 | 2,134 | <0.1 | 25 | 491 | 942 |  |
| coordinated_views | tour | 1m | ok | 604 | - | 569-632 | - | - | <0.1 | 24 | 550 | 910 |  |
| coordinated_views.colour_by | action | 1m | ok | 7 | - | 6-9 | 0 | 62 | <0.1 | 0 | 455 | 856 | sample |
| groups | cold | 1m | ok | 228 | - | 127-239 | 3,278 | 2,884 | <0.1 | 0 | 452 | 712 |  |
| groups | tour | 1m | ok | 233 | - | 216-320 | - | - | <0.1 | 0 | 555 | 915 |  |
| groups.group | action | 1m | ok | 81 | - | 74-162 | 1,085 | 320 | <0.1 | 0 | 519 | 661 | seurat_clusters |
| groups.percent | action | 1m | ok | 8 | - | 7-9 | 0 | 0 | <0.1 | 0 | 535 | 672 | TRUE |
| groups.plot_type | action | 1m | ok | 9 | - | 7-11 | 0 | 0 | <0.1 | 0 | 550 | 662 | Sankey plot |
| geneExpression | cold | 1m | ok | 300 | - | 239-331 | 2,837 | 1,335 | <0.1 | 0 | 521 | 936 |  |
| geneExpression | tour | 1m | ok | 154 | - | 101-268 | - | - | <0.1 | 0 | 531 | 912 |  |
| geneExpression.gene | action | 1m | ok | 436 | - | 146-469 | 468 | 0 | 5.5 | 0 | 668 | 991 | 0610007P14Rik |
| geneExpression.genes12 | action | 1m | ok | 456 | - | 318-575 | 963 | 0 | 10.5 | 0 | 839 | 1,016 | 0610007P14Rik 0610009B22Rik 0610009L18Rik 0610009O20Rik 0610010F05Rik 0610010K14Rik 0610011F06Rik 0610012D04Rik 0610012G03Rik 0610025J13Rik 0610030E20Rik 0610031O16Rik |
| trajectory | cold | 1m | ok | 296 | - | 159-346 | 3,038 | 2,270 | <0.1 | 0 | 629 | 1,041 |  |
| trajectory | tour | 1m | ok | 161 | - | 91-261 | - | - | <0.1 | 0 | 565 | 1,070 |  |
| trajectory.colour_by | action | 1m | ok | 108 | - | 10-286 | 458 | 49 | <0.1 | 0 | 482 | 1,075 | state |
| color_management | cold | 1m | ok | 132 | - | 80-168 | 2,754 | 2,969 | <0.1 | 0 | 452 | 720 |  |
| color_management | tour | 1m | ok | 108 | - | 101-126 | - | - | <0.1 | 0 | 568 | 1,068 |  |
| geneIdConversion | cold | 1m | ok | 241 | - | 115-270 | 2,937 | 2,474 | 0.3 | 0 | 453 | 729 |  |
| geneIdConversion | tour | 1m | ok | 224 | - | 117-244 | - | - | 0.3 | 0 | 511 | 1,059 |  |
| about | cold | 1m | ok | 12 | - | 10-85 | 2,706 | 3,142 | <0.1 | 0 | 432 | 711 |  |
| about | tour | 1m | ok | 123 | - | 110-126 | 0 | - | <0.1 | 0 | 500 | 1,024 |  |
| immune_repertoire | cold | ren | ok | 844 | - | 755-933 | 3,039 | 1,420 | <0.1 | 0 | 917 | 917 |  |
| immune_repertoire.tab | action | ren | ok | 123 | - | 119-193 | 312 | 0 | <0.1 | 0 | 785 | 899 | Abundance |
| hla_tcr_motifs | cold | ren | ok | 261 | - | 236-312 | 564 | 0 | <0.1 | 0 | 707 | 758 |  |
| hla_tcr_motifs.colour_by | action | ren | ok | 8 | - | 8-81 | 0 | 0 | <0.1 | 0 | 706 | 807 | major_type |
| extra_material | cold | ren | ok | 364 | - | 226-373 | 481 | 0 | <0.1 | 0 | 707 | 706 |  |
| extra_material.content | action | ren | ok | 129 | - | 115-196 | 231 | 0 | <0.1 | 0 | 708 | 723 | extra_material_table_number_formatting=off |
| spatial | cold | cosmx | ok | 1,478 | - | 1,419-1,537 | 1,298 | 0 | 0.6 | 117 | 994 | 978 |  |
| spatial.section | action | cosmx | ok | 6 | - | 5-7 | 205 | 0 | <0.1 | 0 | 933 | 987 | spatial_projection_sample=Lung5_Rep2 |
| markerGenes | cold | example | ok | 334 | - | 324-412 | 3,063 | 2,809 | <0.1 | 0 | 531 | 727 |  |
| markerGenes.table | action | example | ok | 98 | - | 72-153 | 1,082 | 339 | <0.1 | 0 | 520 | 702 | marker_genes_table_select_group_level=1 |
| mostExpressedGenes | cold | example | ok | 320 | - | 263-328 | 3,124 | 3,212 | <0.1 | 0 | 531 | 705 |  |
| mostExpressedGenes.group | action | example | ok | 196 | - | 185-237 | 356 | 49 | <0.1 | 0 | 542 | 680 | seurat_clusters |
| enrichedPathways | cold | example | ok | 251 | - | 226-849 | 2,739 | 1,684 | <0.1 | 0 | 568 | 717 |  |
| enrichedPathways.table | action | example | ok | 9 | - | 7-80 | 876 | 149 | <0.1 | 0 | 613 | 689 | enriched_pathways_selected_method=cerebro_GSVA |
| trekker | cold | demo_trekker | ok | 138 | - | 129-167 | 3,074 | 3,378 | 0.1 | 0 | 518 | 681 |  |
| trekker.colour_by | action | demo_trekker | ok | 7 | - | 7-8 | 0 | 409 | 0.1 | 0 | 480 | 656 | cluster |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 84 | 1,041 | 1,124 | 0.6 |
| ren | 21 | 918 | 950 | 0.6 |
| cosmx | 7 | 1,021 | 1,010 | 0.6 |
| example | 21 | 622 | 735 | 0.6 |
| demo_trekker | 7 | 585 | 712 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,720 | ok |
| 1m | cell_names | 3,700 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 40 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 610 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 540 | ok |
| 1m | linked_bundle_json | 4,700 | ok |
| ren | read_crb | 1,790 | ok |
| ren | cell_names | 3,240 | ok |
| ren | metadata | 0 | ok |
| ren | projection | 0 | ok |
| ren | gene_row_first | 40 | ok |
| ren | gene_row_repeat | 50 | ok |
| ren | gene_block_12 | 20 | ok |
| ren | mean_expression_12 | 1,070 | ok |
| ren | cells_10pct_genes_12 | 220 | ok |
| ren | linked_bundle_build | 6,000 | ok |
| ren | linked_bundle_json | 6,030 | ok |
| cosmx | read_crb | 720 | ok |
| cosmx | cell_names | 2,580 | ok |
| cosmx | metadata | 0 | ok |
| cosmx | projection | 0 | ok |
| cosmx | gene_row_first | 10 | ok |
| cosmx | gene_row_repeat | 30 | ok |
| cosmx | gene_block_12 | 20 | ok |
| cosmx | mean_expression_12 | 320 | ok |
| cosmx | cells_10pct_genes_12 | 180 | ok |
| cosmx | linked_bundle_build | 1,240 | ok |
| cosmx | linked_bundle_json | 4,570 | ok |
| example | read_crb | 590 | ok |
| example | cell_names | 0 | ok |
| example | metadata | 0 | ok |
| example | projection | 0 | ok |
| example | gene_row_first | 0 | ok |
| example | gene_row_repeat | 10 | ok |
| example | gene_block_12 | 0 | ok |
| example | mean_expression_12 | 0 | ok |
| example | cells_10pct_genes_12 | 0 | ok |
| example | linked_bundle_build | 0 | ok |
| example | linked_bundle_json | 10 | ok |
| demo_trekker | read_crb | 600 | ok |
| demo_trekker | cell_names | 0 | ok |
| demo_trekker | metadata | 0 | ok |
| demo_trekker | projection | 0 | ok |
| demo_trekker | gene_row_first | 0 | ok |
| demo_trekker | gene_row_repeat | 20 | ok |
| demo_trekker | gene_block_12 | 0 | ok |
| demo_trekker | mean_expression_12 | 0 | ok |
| demo_trekker | cells_10pct_genes_12 | 0 | ok |
| demo_trekker | linked_bundle_build | 0 | ok |
| demo_trekker | linked_bundle_json | 30 | ok |

