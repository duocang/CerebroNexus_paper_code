# Viewer performance: CerebroNexus 8.0.0

- Run: `20261130-010603_8.0.0_24bbc02`
- Revision: 24bbc029c3dba0df4e6af6f6ab69292bbed471fd (`24bbc029c3db`)
- Rounds: 7; sessions: 140, failed twice: 0
- Datasets: 1m, ren, cosmx, example, demo_trekker
- Machine: NUIOI; Microsoft Windows 11 Pro 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.38, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `20261130-010603_8.5.7_58427f0` (this run is the baseline), session by session in turn
- Host before the sessions: median 4.8 % CPU, at most 13.9 %; waited 38 s in all

## Problems

- the warm-up left nothing in the cache directory: every later start found it empty (a Viewer that keeps nothing, or a directory it could not write)

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| loadData | initial | 1m | ok | 778 | - | 752-827 | 1,294 | 4,514 | <0.1 | 191 | 1,130 | 700 |  |
| loadData.switch | action | 1m | ok | 499 | - | 124-1,142 | 1,261 | 351 | <0.1 | 516 | 702 | 728 | Demo dataset |
| loadData.switch_back | action | 1m | ok | 123 | - | 11-1,172 | 1,242 | 504 | <0.1 | 107 | 698 | 739 | Second dataset |
| overview | cold | 1m | ok | 439 | - | 315-885 | 727 | 34 | <0.1 | 5 | 739 | 927 |  |
| overview | first_start | 1m | ok | 2,190 | 2,064 | 1,994-2,351 | 3,131 | 3,289 | <0.1 | 1,173 | 1,133 | 910 |  |
| overview | first_plot | 1m | ok | 2,336 | 2,159 | 2,052-2,659 | 3,116 | 3,360 | <0.1 | 1,168 | 1,131 | 920 |  |
| overview.colour_by | action | 1m | ok | 224 | - | 180-310 | 70 | 0 | <0.1 | 0 | 757 | 929 | sample |
| overview.zoom | action | 1m | ok | 127 | - | 118-140 | 0 | 0 | <0.1 | 0 | 757 | 877 | in |
| overview.lasso | action | 1m | ok | 302 | - | 262-383 | 281 | 0 | 0.2 | 0 | 759 | 891 | middle 40% |
| coordinated_views | cold | 1m | ok | 818 | - | 762-941 | 706 | 0 | <0.1 | 477 | 735 | 919 |  |
| coordinated_views | tour | 1m | ok | 820 | - | 780-853 | - | - | <0.1 | 466 | 735 | 808 |  |
| coordinated_views.colour_by | action | 1m | ok | 13 | - | 12-189 | 0 | 0 | 1.3 | 0 | 779 | 945 | sample |
| groups | cold | 1m | ok | 127 | - | 72-149 | 349 | 0 | <0.1 | 0 | 727 | 685 |  |
| groups | tour | 1m | ok | 329 | - | 310-363 | - | - | <0.1 | 51 | 738 | 812 |  |
| groups.group | action | 1m | ok | 121 | - | 104-127 | 219 | 0 | <0.1 | 0 | 716 | 693 | seurat_clusters |
| groups.percent | action | 1m | ok | 190 | - | 129-223 | 0 | 0 | <0.1 | 0 | 714 | 688 | on |
| groups.plot_type | action | 1m | ok | 108 | - | 103-140 | 0 | 0 | <0.1 | 0 | 714 | 661 | Sankey plot |
| geneExpression | cold | 1m | ok | 594 | - | 508-660 | 1,093 | 0 | <0.1 | 279 | 730 | 961 |  |
| geneExpression | tour | 1m | ok | 407 | - | 387-503 | - | - | <0.1 | 99 | 747 | 914 |  |
| geneExpression.gene | action | 1m | ok | 514 | - | 350-872 | 426 | 0 | 5.5 | 0 | 847 | 1,106 | 0610007P14Rik |
| geneExpression.genes12 | action | 1m | ok | 938 | - | 857-968 | 586 | 0 | 10.5 | 0 | 1,137 | 1,114 | 0610007P14Rik 0610009B22Rik 0610009L18Rik 0610009O20Rik 0610010F05Rik 0610010K14Rik 0610011F06Rik 0610012D04Rik 0610012G03Rik 0610025J13Rik 0610030E20Rik 0610031O16Rik |
| trajectory | cold | 1m | ok | 516 | - | 483-595 | 901 | 0 | 5.1 | 358 | 895 | 968 |  |
| trajectory | tour | 1m | ok | 629 | - | 601-730 | - | - | 5.1 | 286 | 784 | 1,058 |  |
| trajectory.colour_by | action | 1m | ok | 214 | - | 11-268 | 177 | 0 | 5.1 | 0 | 972 | 1,105 | state |
| color_management | cold | 1m | ok | 228 | - | 176-279 | 236 | 129 | <0.1 | 0 | 699 | 667 |  |
| color_management | tour | 1m | ok | 520 | - | 203-550 | - | - | <0.1 | 209 | 770 | 1,048 |  |
| geneIdConversion | cold | 1m | ok | 628 | - | 354-704 | 520 | 46 | 0.3 | 337 | 770 | 693 |  |
| geneIdConversion | tour | 1m | ok | 651 | - | 628-724 | - | - | 0.3 | 369 | 759 | 1,021 |  |
| about | cold | 1m | ok | 113 | - | 106-127 | 0 | 425 | <0.1 | 0 | 697 | 669 |  |
| about | tour | 1m | ok | 122 | - | 107-209 | 0 | - | <0.1 | 0 | 717 | 1,005 |  |
| immune_repertoire | cold | ren | ok | 910 | - | 726-1,224 | 997 | 1,394 | 2.6 | 212 | 707 | 941 |  |
| immune_repertoire.tab | action | ren | ok | 757 | - | 437-1,222 | 647 | 0 | 0.2 | 0 | 731 | 955 | Abundance |
| hla_tcr_motifs | cold | ren | ok | 606 | - | 538-632 | 597 | 1,845 | <0.1 | 285 | 530 | 774 |  |
| hla_tcr_motifs.colour_by | action | ren | ok | 12 | - | 8-19 | 0 | 0 | <0.1 | 0 | 523 | 766 | major_type |
| extra_material | cold | ren | ok | 512 | - | 454-594 | 437 | 1,858 | <0.1 | 214 | 514 | 750 |  |
| extra_material.content | action | ren | ok | 122 | - | 104-223 | 0 | 298 | <0.1 | 0 | 513 | 730 | extra_material_table_number_formatting=off |
| spatial | cold | cosmx | ok | 720 | - | 660-998 | 1,105 | 1,843 | 0.1 | 270 | 758 | 826 |  |
| spatial.section | action | cosmx | ok | 214 | - | 191-328 | 465 | 65 | 0.1 | 0 | 715 | 819 | spatial_projection_sample=Lung5_Rep2 |
| markerGenes | cold | example | ok | 448 | - | 324-541 | 387 | 3,717 | <0.1 | 0 | 415 | 722 |  |
| markerGenes.table | action | example | ok | 110 | - | 92-196 | 227 | 454 | <0.1 | 0 | 415 | 709 | marker_genes_table_select_group_level=1 |
| mostExpressedGenes | cold | example | ok | 445 | - | 293-511 | 405 | 3,707 | <0.1 | 0 | 415 | 705 |  |
| mostExpressedGenes.group | action | example | ok | 213 | - | 122-235 | 257 | 100 | <0.1 | 0 | 415 | 699 | seurat_clusters |
| enrichedPathways | cold | example | ok | 486 | - | 366-601 | 400 | 3,626 | <0.1 | 0 | 415 | 720 |  |
| enrichedPathways.table | action | example | ok | 240 | - | 203-275 | 0 | 0 | <0.1 | 0 | 413 | 695 | enriched_pathways_selected_method=cerebro_GSVA |
| trekker | cold | demo_trekker | ok | 148 | - | 146-183 | 254 | 3,846 | 0.1 | 0 | 415 | 686 |  |
| trekker.colour_by | action | demo_trekker | ok | 12 | - | 10-13 | 0 | 665 | 0.1 | 0 | 414 | 676 | cluster |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 84 | 1,416 | 1,141 | 5.6 |
| ren | 21 | 977 | 995 | 3.6 |
| cosmx | 7 | 1,062 | 837 | 4.0 |
| example | 21 | 422 | 734 | 2.8 |
| demo_trekker | 7 | 422 | 691 | 2.8 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 2,580 | ok |
| 1m | cell_names | 2,660 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 50 | ok |
| 1m | gene_row_repeat | 50 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 720 | ok |
| 1m | cells_10pct_genes_12 | 280 | ok |
| 1m | linked_bundle_build | 650 | ok |
| 1m | linked_bundle_json | 5,070 | ok |
| ren | read_crb | 2,170 | ok |
| ren | cell_names | 2,940 | ok |
| ren | metadata | 0 | ok |
| ren | projection | 0 | ok |
| ren | gene_row_first | 40 | ok |
| ren | gene_row_repeat | 50 | ok |
| ren | gene_block_12 | 10 | ok |
| ren | mean_expression_12 | 1,140 | ok |
| ren | cells_10pct_genes_12 | 230 | ok |
| ren | linked_bundle_build | 6,060 | ok |
| ren | linked_bundle_json | 6,860 | ok |
| cosmx | read_crb | 1,030 | ok |
| cosmx | cell_names | 2,150 | ok |
| cosmx | metadata | 0 | ok |
| cosmx | projection | 0 | ok |
| cosmx | gene_row_first | 20 | ok |
| cosmx | gene_row_repeat | 30 | ok |
| cosmx | gene_block_12 | 10 | ok |
| cosmx | mean_expression_12 | 310 | ok |
| cosmx | cells_10pct_genes_12 | 180 | ok |
| cosmx | linked_bundle_build | 1,140 | ok |
| cosmx | linked_bundle_json | 4,370 | ok |
| example | read_crb | 30 | ok |
| example | cell_names | 0 | ok |
| example | metadata | 0 | ok |
| example | projection | 0 | ok |
| example | gene_row_first | 0 | ok |
| example | gene_row_repeat | 20 | ok |
| example | gene_block_12 | 0 | ok |
| example | mean_expression_12 | 0 | ok |
| example | cells_10pct_genes_12 | 0 | ok |
| example | linked_bundle_build | 0 | ok |
| example | linked_bundle_json | 0 | ok |
| demo_trekker | read_crb | 40 | ok |
| demo_trekker | cell_names | 0 | ok |
| demo_trekker | metadata | 0 | ok |
| demo_trekker | projection | 0 | ok |
| demo_trekker | gene_row_first | 0 | ok |
| demo_trekker | gene_row_repeat | 10 | ok |
| demo_trekker | gene_block_12 | 0 | ok |
| demo_trekker | mean_expression_12 | 0 | ok |
| demo_trekker | cells_10pct_genes_12 | 0 | ok |
| demo_trekker | linked_bundle_build | 0 | ok |
| demo_trekker | linked_bundle_json | 30 | ok |

