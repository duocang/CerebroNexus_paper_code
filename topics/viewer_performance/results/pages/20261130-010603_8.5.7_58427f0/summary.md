# Viewer performance: CerebroNexus 8.5.7

- Run: `20261130-010603_8.5.7_58427f0`
- Revision: 58427f08ee3cfd9bb03024d46aef222faa797a24 (`58427f08ee3c`)
- Rounds: 7; sessions: 140, failed twice: 0
- Datasets: 1m, ren, cosmx, example, demo_trekker
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.38, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `20261130-010603_8.0.0_24bbc02` (this run is the candidate), session by session in turn
- Host before the sessions: median 4.8 % CPU, at most 13.2 %; waited 299 s in all

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| loadData | initial | 1m | ok | 1,637 | - | 45-1,707 | 14,132 | 13,445 | <0.1 | 516 | 685 | 717 |  |
| loadData.switch | action | 1m | ok | 512 | - | 465-556 | 5,280 | 4,148 | <0.1 | 516 | 741 | 736 | Demo dataset |
| loadData.switch_back | action | 1m | ok | 518 | - | 464-549 | 1,502 | 354 | <0.1 | 516 | 710 | 750 | Second dataset |
| overview | cold | 1m | ok | 80 | - | 75-85 | 3,086 | 2,066 | <0.1 | 0 | 478 | 928 |  |
| overview | first_start | 1m | ok | 3,141 | 3,000 | 2,947-3,536 | 10,608 | 6,898 | <0.1 | 605 | 1,062 | 980 |  |
| overview | first_plot | 1m | ok | 2,200 | 1,900 | 2,012-2,385 | 9,873 | 8,323 | <0.1 | 70 | 932 | 977 |  |
| overview.colour_by | action | 1m | ok | 9 | - | 8-22 | 1,955 | 1,239 | <0.1 | 0 | 481 | 885 | sample |
| overview.zoom | action | 1m | ok | 143 | - | 125-167 | 0 | 0 | <0.1 | 0 | 482 | 861 | in |
| overview.lasso | action | 1m | ok | 289 | - | 284-302 | 319 | 0 | 0.2 | 0 | 547 | 905 | middle 40% |
| coordinated_views | cold | 1m | ok | 626 | - | 532-701 | 3,416 | 2,166 | <0.1 | 19 | 484 | 929 |  |
| coordinated_views | tour | 1m | ok | 678 | - | 582-722 | - | - | <0.1 | 29 | 600 | 832 |  |
| coordinated_views.colour_by | action | 1m | ok | 30 | - | 10-35 | 2,072 | 1,407 | <0.1 | 0 | 458 | 857 | sample |
| groups | cold | 1m | ok | 227 | - | 224-635 | 2,897 | 2,229 | <0.1 | 0 | 550 | 709 |  |
| groups | tour | 1m | ok | 293 | - | 217-326 | - | - | <0.1 | 0 | 605 | 832 |  |
| groups.group | action | 1m | ok | 123 | - | 87-138 | 262 | 339 | <0.1 | 0 | 571 | 676 | seurat_clusters |
| groups.percent | action | 1m | ok | 8 | - | 7-11 | 0 | 0 | <0.1 | 0 | 571 | 677 | TRUE |
| groups.plot_type | action | 1m | ok | 8 | - | 7-9 | 0 | 0 | <0.1 | 0 | 571 | 669 | Sankey plot |
| geneExpression | cold | 1m | ok | 315 | - | 142-399 | 3,580 | 2,189 | <0.1 | 0 | 464 | 955 |  |
| geneExpression | tour | 1m | ok | 177 | - | 124-352 | - | - | <0.1 | 0 | 574 | 923 |  |
| geneExpression.gene | action | 1m | ok | 252 | - | 238-459 | 564 | 0 | 5.5 | 0 | 777 | 993 | 0610007P14Rik |
| geneExpression.genes12 | action | 1m | ok | 464 | - | 313-495 | 2,692 | 1,266 | 10.5 | 0 | 806 | 1,039 | 0610007P14Rik 0610009B22Rik 0610009L18Rik 0610009O20Rik 0610010F05Rik 0610010K14Rik 0610011F06Rik 0610012D04Rik 0610012G03Rik 0610025J13Rik 0610030E20Rik 0610031O16Rik |
| trajectory | cold | 1m | ok | 196 | - | 148-235 | 1,866 | 347 | <0.1 | 0 | 736 | 1,035 |  |
| trajectory | tour | 1m | ok | 153 | - | 144-197 | - | - | <0.1 | 0 | 618 | 1,054 |  |
| trajectory.colour_by | action | 1m | ok | 152 | - | 12-238 | 2,442 | 1,655 | <0.1 | 0 | 737 | 1,103 | state |
| color_management | cold | 1m | ok | 132 | - | 108-142 | 2,955 | 2,643 | <0.1 | 0 | 460 | 726 |  |
| color_management | tour | 1m | ok | 117 | - | 98-125 | - | - | <0.1 | 0 | 618 | 1,057 |  |
| geneIdConversion | cold | 1m | ok | 260 | - | 127-634 | 2,932 | 2,467 | 0.3 | 0 | 460 | 736 |  |
| geneIdConversion | tour | 1m | ok | 253 | - | 226-329 | - | - | 0.3 | 0 | 629 | 1,045 |  |
| about | cold | 1m | ok | 128 | - | 11-415 | 1,578 | 1,804 | <0.1 | 0 | 479 | 673 |  |
| about | tour | 1m | ok | 112 | - | 108-148 | 0 | - | <0.1 | 0 | 552 | 994 |  |
| immune_repertoire | cold | ren | ok | 744 | - | 558-765 | 3,406 | 1,915 | <0.1 | 0 | 844 | 929 |  |
| immune_repertoire.tab | action | ren | ok | 133 | - | 107-206 | 1,109 | 240 | <0.1 | 0 | 711 | 922 | Abundance |
| hla_tcr_motifs | cold | ren | ok | 330 | - | 243-466 | 622 | 0 | <0.1 | 0 | 707 | 767 |  |
| hla_tcr_motifs.colour_by | action | ren | ok | 16 | - | 9-73 | 84 | 0 | <0.1 | 0 | 706 | 799 | major_type |
| extra_material | cold | ren | ok | 392 | - | 224-444 | 1,373 | 407 | <0.1 | 0 | 706 | 712 |  |
| extra_material.content | action | ren | ok | 127 | - | 122-143 | 241 | 0 | <0.1 | 0 | 708 | 731 | extra_material_table_number_formatting=off |
| spatial | cold | cosmx | ok | 1,458 | - | 1,364-1,537 | 4,161 | 1,972 | 0.6 | 54 | 1,014 | 990 |  |
| spatial.section | action | cosmx | ok | 9 | - | 6-17 | 427 | 0 | <0.1 | 0 | 847 | 1,001 | spatial_projection_sample=Lung5_Rep2 |
| markerGenes | cold | example | ok | 471 | - | 283-1,371 | 3,006 | 2,375 | <0.1 | 0 | 531 | 709 |  |
| markerGenes.table | action | example | ok | 135 | - | 89-225 | 200 | 153 | <0.1 | 0 | 518 | 703 | marker_genes_table_select_group_level=1 |
| mostExpressedGenes | cold | example | ok | 328 | - | 224-441 | 3,096 | 2,337 | <0.1 | 0 | 530 | 707 |  |
| mostExpressedGenes.group | action | example | ok | 221 | - | 184-249 | 321 | 305 | <0.1 | 0 | 541 | 685 | seurat_clusters |
| enrichedPathways | cold | example | ok | 519 | - | 257-558 | 596 | 8 | <0.1 | 0 | 587 | 702 |  |
| enrichedPathways.table | action | example | ok | 14 | - | 9-119 | 1,743 | 695 | <0.1 | 0 | 620 | 689 | enriched_pathways_selected_method=cerebro_GSVA |
| trekker | cold | demo_trekker | ok | 147 | - | 135-236 | 1,009 | 404 | 0.1 | 0 | 563 | 698 |  |
| trekker.colour_by | action | demo_trekker | ok | 10 | - | 8-16 | 0 | 0 | 0.1 | 0 | 583 | 680 | cluster |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 84 | 1,072 | 1,132 | 0.6 |
| ren | 21 | 846 | 941 | 0.6 |
| cosmx | 7 | 1,018 | 1,046 | 0.6 |
| example | 21 | 622 | 731 | 0.6 |
| demo_trekker | 7 | 593 | 719 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 1,770 | ok |
| 1m | cell_names | 3,630 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 640 | ok |
| 1m | cells_10pct_genes_12 | 280 | ok |
| 1m | linked_bundle_build | 570 | ok |
| 1m | linked_bundle_json | 4,850 | ok |
| ren | read_crb | 1,900 | ok |
| ren | cell_names | 3,270 | ok |
| ren | metadata | 0 | ok |
| ren | projection | 0 | ok |
| ren | gene_row_first | 50 | ok |
| ren | gene_row_repeat | 50 | ok |
| ren | gene_block_12 | 30 | ok |
| ren | mean_expression_12 | 1,090 | ok |
| ren | cells_10pct_genes_12 | 230 | ok |
| ren | linked_bundle_build | 6,020 | ok |
| ren | linked_bundle_json | 6,130 | ok |
| cosmx | read_crb | 750 | ok |
| cosmx | cell_names | 2,700 | ok |
| cosmx | metadata | 0 | ok |
| cosmx | projection | 0 | ok |
| cosmx | gene_row_first | 20 | ok |
| cosmx | gene_row_repeat | 30 | ok |
| cosmx | gene_block_12 | 20 | ok |
| cosmx | mean_expression_12 | 330 | ok |
| cosmx | cells_10pct_genes_12 | 170 | ok |
| cosmx | linked_bundle_build | 1,160 | ok |
| cosmx | linked_bundle_json | 4,700 | ok |
| example | read_crb | 610 | ok |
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
| demo_trekker | gene_row_repeat | 20 | ok |
| demo_trekker | gene_block_12 | 0 | ok |
| demo_trekker | mean_expression_12 | 0 | ok |
| demo_trekker | cells_10pct_genes_12 | 0 | ok |
| demo_trekker | linked_bundle_build | 0 | ok |
| demo_trekker | linked_bundle_json | 30 | ok |

