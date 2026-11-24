# Viewer performance: CerebroNexus 8.4.0

- Run: `cerebronexus-8.4.0_20261115-172222_b3d0a2c`
- Revision: perf/viewer-open-speed (`b3d0a2c9d043`)
- Rounds: 7; sessions: 140, failed twice: 0
- Datasets: 1m, ren, cosmx, example, demo_trekker
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/157.0.8103.52, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Host before the sessions: median 3.7 % CPU, at most 13.2 %; waited 18 s in all

## Problems

- not finished in every round: extra_material.content, markerGenes.table

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| loadData | initial | 1m | ok | 1,305 | - | 45-1,517 | 11,545 | 9,846 | <0.1 | 0 | 908 | 641 |  |
| loadData.switch | action | 1m | ok | 363 | - | 329-393 | 3,732 | 2,601 | <0.1 | 0 | 989 | 639 | Demo dataset |
| loadData.switch_back | action | 1m | ok | 385 | - | 354-448 | 1,445 | 355 | <0.1 | 0 | 957 | 634 | Second dataset |
| overview | cold | 1m | ok | 107 | - | 91-119 | 403 | 0 | <0.1 | 0 | 555 | 842 |  |
| overview | first_start | 1m | ok | 3,562 | 3,342 | 3,279-5,007 | 12,799 | 6,906 | <0.1 | 644 | 1,145 | 807 |  |
| overview | first_plot | 1m | ok | 2,099 | 2,480 | 2,039-2,587 | 11,105 | 8,466 | <0.1 | 0 | 735 | 875 |  |
| overview.colour_by | action | 1m | ok | 264 | - | 12-317 | 440 | 0 | <0.1 | 0 | 553 | 844 | sample |
| overview.zoom | action | 1m | ok | 6 | - | 6-10 | 0 | 0 | <0.1 | 0 | 552 | 805 | in |
| overview.lasso | action | 1m | ok | 123 | - | 85-338 | 1,958 | 1,012 | 0.2 | 0 | 560 | 767 | middle 40% |
| coordinated_views | cold | 1m | ok | 370 | - | 235-383 | 617 | 0 | <0.1 | 0 | 582 | 861 |  |
| coordinated_views | tour | 1m | ok | 343 | - | 186-499 | - | - | <0.1 | 0 | 591 | 863 |  |
| coordinated_views.colour_by | action | 1m | ok | 9 | - | 8-14 | 0 | 0 | <0.1 | 0 | 513 | 865 | sample |
| groups | cold | 1m | ok | 189 | - | 162-214 | 414 | 0 | <0.1 | 0 | 545 | 629 |  |
| groups | tour | 1m | ok | 220 | - | 144-297 | - | - | <0.1 | 0 | 554 | 860 |  |
| groups.group | action | 1m | ok | 148 | - | 15-193 | 307 | 0 | <0.1 | 0 | 556 | 638 | seurat_clusters |
| groups.plot_type | action | 1m | ok | 7 | - | 7-8 | 2,439 | 1,690 | <0.1 | 0 | 527 | 719 | Sankey plot |
| groups.percent | action | 1m | ok | 7 | - | 5-8 | 0 | 0 | <0.1 | 0 | 527 | 611 | on |
| geneExpression | cold | 1m | ok | 360 | - | 264-617 | 1,649 | 0 | <0.1 | 0 | 568 | 875 |  |
| geneExpression | tour | 1m | ok | 317 | - | 281-461 | - | - | <0.1 | 0 | 578 | 876 |  |
| geneExpression.gene | action | 1m | ok | 620 | - | 585-731 | 2,943 | 1,459 | 5.5 | 0 | 750 | 1,041 | 0610007P14Rik |
| geneExpression.genes12 | action | 1m | ok | 817 | - | 646-983 | 679 | 0 | 10.5 | 0 | 797 | 984 | 0610007P14Rik 0610009B22Rik 0610009L18Rik 0610009O20Rik 0610010F05Rik 0610010K14Rik 0610011F06Rik 0610012D04Rik 0610012G03Rik 0610025J13Rik 0610030E20Rik 0610031O16Rik |
| trajectory | cold | 1m | ok | 401 | - | 134-658 | 2,241 | 754 | <0.1 | 0 | 721 | 897 |  |
| trajectory | tour | 1m | ok | 167 | - | 123-369 | - | - | <0.1 | 0 | 608 | 961 |  |
| trajectory.colour_by | action | 1m | ok | 14 | - | 9-229 | 93 | 0 | <0.1 | 0 | 513 | 979 | state |
| color_management | cold | 1m | ok | 10 | - | 8-154 | 308 | 144 | <0.1 | 0 | 522 | 624 |  |
| color_management | tour | 1m | ok | 10 | - | 9-202 | - | - | <0.1 | 0 | 606 | 958 |  |
| geneIdConversion | cold | 1m | ok | 174 | - | 165-216 | 336 | 10 | 0.3 | 0 | 527 | 634 |  |
| geneIdConversion | tour | 1m | ok | 173 | - | 10-204 | - | - | 0.3 | 0 | 544 | 930 |  |
| about | cold | 1m | ok | 9 | - | 9-10 | 229 | 136 | <0.1 | 0 | 516 | 616 |  |
| about | tour | 1m | ok | 16 | - | 11-28 | 0 | - | <0.1 | 0 | 540 | 874 |  |
| immune_repertoire | cold | ren | ok | 418 | - | 327-499 | 2,868 | 1,259 | <0.1 | 0 | 588 | 870 |  |
| immune_repertoire.tab | action | ren | ok | 265 | - | 235-289 | 356 | 0 | <0.1 | 0 | 676 | 1,087 | Abundance |
| hla_tcr_motifs | cold | ren | ok | 391 | - | 253-860 | 560 | 0 | <0.1 | 0 | 563 | 669 |  |
| hla_tcr_motifs.colour_by | action | ren | ok | 13 | - | 9-15 | 0 | 0 | <0.1 | 0 | 561 | 683 | major_type |
| extra_material | cold | ren | ok | 409 | - | 306-1,063 | 981 | 79 | <0.1 | 0 | 564 | 663 |  |
| extra_material.content | action | ren | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| spatial | cold | cosmx | ok | 798 | - | 677-1,211 | 1,191 | 0 | <0.1 | 20 | 781 | 748 |  |
| spatial.section | action | cosmx | ok | 142 | - | 117-273 | 1,313 | 283 | <0.1 | 0 | 755 | 758 | spatial_projection_sample=Lung5_Rep2 |
| markerGenes | cold | example | ok | 440 | - | 345-805 | 469 | 0 | <0.1 | 0 | 564 | 643 |  |
| markerGenes.table | action | example | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| mostExpressedGenes | cold | example | ok | 386 | - | 300-599 | 696 | 12 | <0.1 | 0 | 553 | 647 |  |
| mostExpressedGenes.group | action | example | ok | 264 | - | 132-536 | 374 | 0 | <0.1 | 0 | 594 | 654 | seurat_clusters |
| enrichedPathways | cold | example | ok | 543 | - | 470-624 | 591 | 0 | <0.1 | 0 | 591 | 653 |  |
| enrichedPathways.table | action | example | ok | 305 | - | 213-362 | 100 | 0 | <0.1 | 0 | 593 | 655 | enriched_pathways_selected_method=cerebro_GSVA |
| trekker | cold | demo_trekker | ok | 147 | - | 113-294 | 627 | 75 | 0.1 | 0 | 546 | 649 |  |
| trekker.colour_by | action | demo_trekker | ok | 13 | - | 9-20 | 0 | 0 | 0.1 | 0 | 569 | 647 | cluster |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 84 | 1,154 | 1,057 | 0.6 |
| ren | 21 | 676 | 1,142 | 0.6 |
| cosmx | 7 | 794 | 799 | 0.6 |
| example | 21 | 616 | 704 | 0.6 |
| demo_trekker | 7 | 595 | 698 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 2,220 | ok |
| 1m | cell_names | 3,740 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 630 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 540 | ok |
| 1m | linked_bundle_json | 4,720 | ok |
| ren | read_crb | 1,770 | ok |
| ren | cell_names | 3,510 | ok |
| ren | metadata | 0 | ok |
| ren | projection | 0 | ok |
| ren | gene_row_first | 40 | ok |
| ren | gene_row_repeat | 50 | ok |
| ren | gene_block_12 | 30 | ok |
| ren | mean_expression_12 | 1,060 | ok |
| ren | cells_10pct_genes_12 | 230 | ok |
| ren | linked_bundle_build | 5,820 | ok |
| ren | linked_bundle_json | 5,800 | ok |
| cosmx | read_crb | 820 | ok |
| cosmx | cell_names | 2,630 | ok |
| cosmx | metadata | 0 | ok |
| cosmx | projection | 0 | ok |
| cosmx | gene_row_first | 30 | ok |
| cosmx | gene_row_repeat | 30 | ok |
| cosmx | gene_block_12 | 20 | ok |
| cosmx | mean_expression_12 | 290 | ok |
| cosmx | cells_10pct_genes_12 | 200 | ok |
| cosmx | linked_bundle_build | 1,200 | ok |
| cosmx | linked_bundle_json | 4,650 | ok |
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

