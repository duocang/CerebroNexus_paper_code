# Viewer performance: CerebroNexus 8.5.7

- Run: `cerebronexus-8.5.7_20261129-055652_58427f0`
- Revision: 58427f08ee3cfd9bb03024d46aef222faa797a24 (`58427f08ee3c`)
- Rounds: 7; sessions: 140, failed twice: 0
- Datasets: 1m, ren, cosmx, example, demo_trekker
- Machine: NUIOI; Microsoft Windows 11 专业版 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.38, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Host before the sessions: median 6.6 % CPU, at most 13.9 %; waited 16 s in all

## Problems

- not finished in every round: groups.plot_type

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| loadData | initial | 1m | ok | 1,592 | - | 1,574-1,676 | 4,656 | 2,268 | <0.1 | 535 | 658 | 713 |  |
| loadData.switch | action | 1m | ok | 551 | - | 464-1,018 | 5,404 | 5,157 | <0.1 | 516 | 621 | 746 | Demo dataset |
| loadData.switch_back | action | 1m | ok | 499 | - | 461-550 | 1,583 | 445 | <0.1 | 517 | 709 | 744 | Second dataset |
| overview | cold | 1m | ok | 279 | - | 74-464 | 3,366 | 2,097 | <0.1 | 0 | 556 | 915 |  |
| overview | first_start | 1m | ok | 3,266 | 3,193 | 2,731-3,404 | 10,837 | 6,574 | <0.1 | 536 | 1,024 | 888 |  |
| overview | first_plot | 1m | ok | 2,188 | 2,137 | 1,997-2,267 | 9,825 | 8,353 | <0.1 | 73 | 893 | 928 |  |
| overview.colour_by | action | 1m | ok | 16 | - | 8-158 | 6 | 150 | <0.1 | 0 | 515 | 895 | sample |
| overview.zoom | action | 1m | ok | 128 | - | 126-163 | 0 | 0 | <0.1 | 0 | 521 | 870 | in |
| overview.lasso | action | 1m | ok | 301 | - | 286-338 | 318 | 0 | 0.2 | 0 | 577 | 945 | middle 40% |
| coordinated_views | cold | 1m | ok | 915 | - | 658-1,106 | 3,731 | 2,009 | <0.1 | 358 | 553 | 955 |  |
| coordinated_views | tour | 1m | ok | 659 | - | 575-687 | - | - | <0.1 | 22 | 654 | 903 |  |
| coordinated_views.colour_by | action | 1m | ok | 11 | - | 7-14 | 1,126 | 475 | <0.1 | 0 | 478 | 857 | sample |
| groups | cold | 1m | ok | 420 | - | 283-600 | 3,252 | 2,428 | <0.1 | 0 | 464 | 717 |  |
| groups | tour | 1m | ok | 315 | - | 300-328 | - | - | <0.1 | 0 | 610 | 909 |  |
| groups.group | action | 1m | ok | 124 | - | 88-147 | 1,970 | 1,126 | <0.1 | 0 | 538 | 669 | seurat_clusters |
| groups.plot_type | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| groups.percent | action | 1m | ok | 3 | - | 3-4 | 0 | 0 | <0.1 | 0 | 545 | 662 | on |
| geneExpression | cold | 1m | ok | 342 | - | 147-383 | 868 | 0 | <0.1 | 0 | 625 | 930 |  |
| geneExpression | tour | 1m | ok | 151 | - | 106-248 | - | - | <0.1 | 0 | 639 | 926 |  |
| geneExpression.gene | action | 1m | ok | 490 | - | 161-510 | 674 | 0 | 5.5 | 0 | 885 | 998 | 0610007P14Rik |
| geneExpression.genes12 | action | 1m | ok | 461 | - | 357-483 | 535 | 0 | 10.5 | 0 | 883 | 1,040 | 0610007P14Rik 0610009B22Rik 0610009L18Rik 0610009O20Rik 0610010F05Rik 0610010K14Rik 0610011F06Rik 0610012D04Rik 0610012G03Rik 0610025J13Rik 0610030E20Rik 0610031O16Rik |
| trajectory | cold | 1m | ok | 198 | - | 182-497 | 3,322 | 1,928 | <0.1 | 0 | 675 | 1,037 |  |
| trajectory | tour | 1m | ok | 154 | - | 149-164 | - | - | <0.1 | 0 | 676 | 1,063 |  |
| trajectory.colour_by | action | 1m | ok | 154 | - | 13-185 | 1,401 | 525 | <0.1 | 0 | 503 | 1,047 | state |
| color_management | cold | 1m | ok | 153 | - | 111-313 | 3,142 | 2,438 | <0.1 | 0 | 464 | 716 |  |
| color_management | tour | 1m | ok | 123 | - | 112-149 | - | - | <0.1 | 0 | 674 | 1,056 |  |
| geneIdConversion | cold | 1m | ok | 525 | - | 126-603 | 3,354 | 2,207 | 0.3 | 0 | 465 | 731 |  |
| geneIdConversion | tour | 1m | ok | 242 | - | 139-292 | - | - | 0.3 | 0 | 684 | 1,050 |  |
| about | cold | 1m | ok | 126 | - | 97-537 | 606 | 158 | <0.1 | 0 | 498 | 669 |  |
| about | tour | 1m | ok | 107 | - | 103-127 | 0 | - | <0.1 | 0 | 604 | 1,022 |  |
| immune_repertoire | cold | ren | ok | 703 | - | 645-871 | 2,916 | 1,428 | <0.1 | 0 | 869 | 920 |  |
| immune_repertoire.tab | action | ren | ok | 229 | - | 127-264 | 356 | 0 | <0.1 | 0 | 869 | 908 | Abundance |
| hla_tcr_motifs | cold | ren | ok | 343 | - | 240-369 | 615 | 64 | <0.1 | 0 | 737 | 757 |  |
| hla_tcr_motifs.colour_by | action | ren | ok | 10 | - | 7-68 | 43 | 0 | <0.1 | 0 | 736 | 795 | major_type |
| extra_material | cold | ren | ok | 288 | - | 221-386 | 1,598 | 650 | <0.1 | 0 | 714 | 717 |  |
| extra_material.content | action | ren | ok | 125 | - | 121-150 | 621 | 0 | <0.1 | 0 | 738 | 727 | extra_material_table_number_formatting=off |
| spatial | cold | cosmx | ok | 1,414 | - | 1,388-1,484 | 2,963 | 853 | 0.6 | 54 | 921 | 981 |  |
| spatial.section | action | cosmx | ok | 6 | - | 6-9 | 249 | 0 | <0.1 | 0 | 813 | 978 | spatial_projection_sample=Lung5_Rep2 |
| markerGenes | cold | example | ok | 543 | - | 280-563 | 3,005 | 2,474 | <0.1 | 0 | 518 | 708 |  |
| markerGenes.table | action | example | ok | 115 | - | 88-215 | 315 | 0 | <0.1 | 0 | 512 | 702 | marker_genes_table_select_group_level=1 |
| mostExpressedGenes | cold | example | ok | 297 | - | 229-349 | 3,013 | 2,348 | <0.1 | 0 | 551 | 689 |  |
| mostExpressedGenes.group | action | example | ok | 219 | - | 185-305 | 933 | 570 | <0.1 | 0 | 603 | 691 | seurat_clusters |
| enrichedPathways | cold | example | ok | 342 | - | 205-596 | 3,169 | 2,446 | <0.1 | 0 | 514 | 714 |  |
| enrichedPathways.table | action | example | ok | 16 | - | 7-138 | 461 | 43 | <0.1 | 0 | 482 | 689 | enriched_pathways_selected_method=cerebro_GSVA |
| trekker | cold | demo_trekker | ok | 159 | - | 17-571 | 2,078 | 1,595 | 0.1 | 0 | 548 | 702 |  |
| trekker.colour_by | action | demo_trekker | ok | 10 | - | 8-13 | 0 | 0 | 0.1 | 0 | 569 | 680 | cluster |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 84 | 1,036 | 1,102 | 0.5 |
| ren | 21 | 870 | 948 | 0.5 |
| cosmx | 7 | 923 | 1,027 | 0.6 |
| example | 21 | 604 | 725 | 0.5 |
| demo_trekker | 7 | 586 | 717 | 0.5 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,790 | ok |
| 1m | cell_names | 3,620 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 620 | ok |
| 1m | cells_10pct_genes_12 | 280 | ok |
| 1m | linked_bundle_build | 560 | ok |
| 1m | linked_bundle_json | 4,940 | ok |
| ren | read_crb | 1,910 | ok |
| ren | cell_names | 3,300 | ok |
| ren | metadata | 0 | ok |
| ren | projection | 0 | ok |
| ren | gene_row_first | 30 | ok |
| ren | gene_row_repeat | 50 | ok |
| ren | gene_block_12 | 20 | ok |
| ren | mean_expression_12 | 1,110 | ok |
| ren | cells_10pct_genes_12 | 240 | ok |
| ren | linked_bundle_build | 6,050 | ok |
| ren | linked_bundle_json | 6,310 | ok |
| cosmx | read_crb | 740 | ok |
| cosmx | cell_names | 2,680 | ok |
| cosmx | metadata | 0 | ok |
| cosmx | projection | 0 | ok |
| cosmx | gene_row_first | 20 | ok |
| cosmx | gene_row_repeat | 30 | ok |
| cosmx | gene_block_12 | 20 | ok |
| cosmx | mean_expression_12 | 330 | ok |
| cosmx | cells_10pct_genes_12 | 190 | ok |
| cosmx | linked_bundle_build | 1,190 | ok |
| cosmx | linked_bundle_json | 4,750 | ok |
| example | read_crb | 600 | ok |
| example | cell_names | 0 | ok |
| example | metadata | 0 | ok |
| example | projection | 0 | ok |
| example | gene_row_first | 0 | ok |
| example | gene_row_repeat | 20 | ok |
| example | gene_block_12 | 0 | ok |
| example | mean_expression_12 | 0 | ok |
| example | cells_10pct_genes_12 | 0 | ok |
| example | linked_bundle_build | 0 | ok |
| example | linked_bundle_json | 20 | ok |
| demo_trekker | read_crb | 610 | ok |
| demo_trekker | cell_names | 0 | ok |
| demo_trekker | metadata | 0 | ok |
| demo_trekker | projection | 0 | ok |
| demo_trekker | gene_row_first | 0 | ok |
| demo_trekker | gene_row_repeat | 10 | ok |
| demo_trekker | gene_block_12 | 0 | ok |
| demo_trekker | mean_expression_12 | 10 | ok |
| demo_trekker | cells_10pct_genes_12 | 0 | ok |
| demo_trekker | linked_bundle_build | 0 | ok |
| demo_trekker | linked_bundle_json | 30 | ok |

