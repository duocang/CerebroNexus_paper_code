# Viewer performance: CerebroNexus 8.2.1

- Run: `cerebronexus-8.2.1_20261115-002426_05b2005`
- Revision: HEAD (`05b200515d66`)
- Rounds: 7; sessions: 140, failed twice: 0
- Datasets: 1m, ren, cosmx, example, demo_trekker
- Machine: NUIOI; Microsoft Windows 11 专业版 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/157.0.8103.52, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Host before the sessions: median 3.3 % CPU, at most 10.6 %; waited 28 s in all

## Problems

- not finished in every round: extra_material.content, markerGenes.table

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| loadData | initial | 1m | ok | 49 | - | 34-1,327 | 11,713 | 11,184 | <0.1 | 0 | 885 | 638 |  |
| loadData.switch | action | 1m | ok | 373 | - | 171-431 | 3,792 | 2,863 | <0.1 | 0 | 843 | 640 | Demo dataset |
| loadData.switch_back | action | 1m | ok | 350 | - | 306-392 | 1,369 | 264 | <0.1 | 0 | 814 | 631 | Second dataset |
| overview | cold | 1m | ok | 91 | - | 88-96 | 615 | 0 | <0.1 | 0 | 815 | 836 |  |
| overview | first_start | 1m | ok | 4,020 | 4,020 | 3,576-4,186 | 13,109 | 7,225 | <0.1 | 1,400 | 1,090 | 813 |  |
| overview | first_plot | 1m | ok | 2,213 | 2,213 | 2,006-2,379 | 11,761 | 8,807 | <0.1 | 878 | 743 | 865 |  |
| overview.colour_by | action | 1m | ok | 253 | - | 135-296 | 2,218 | 1,178 | <0.1 | 0 | 807 | 837 | sample |
| overview.zoom | action | 1m | ok | 6 | - | 6-7 | 0 | 1,644 | <0.1 | 0 | 807 | 778 | in |
| overview.lasso | action | 1m | ok | 88 | - | 85-114 | 266 | 0 | 0.2 | 0 | 815 | 763 | middle 40% |
| coordinated_views | cold | 1m | ok | 272 | - | 251-541 | 497 | 0 | <0.1 | 289 | 824 | 871 |  |
| coordinated_views | tour | 1m | ok | 370 | - | 329-547 | - | - | <0.1 | 296 | 836 | 870 |  |
| coordinated_views.colour_by | action | 1m | ok | 9 | - | 7-154 | 145 | 0 | 1.3 | 0 | 804 | 887 | sample |
| groups | cold | 1m | ok | 164 | - | 151-266 | 423 | 158 | <0.1 | 93 | 786 | 645 |  |
| groups | tour | 1m | ok | 121 | - | 110-251 | - | - | <0.1 | 62 | 865 | 871 |  |
| groups.group | action | 1m | ok | 137 | - | 10-237 | 208 | 0 | <0.1 | 0 | 805 | 648 | seurat_clusters |
| groups.plot_type | action | 1m | ok | 7 | - | 6-9 | 0 | 0 | <0.1 | 0 | 803 | 731 | Sankey plot |
| groups.percent | action | 1m | ok | 6 | - | 5-8 | 0 | 0 | <0.1 | 0 | 803 | 673 | on |
| geneExpression | cold | 1m | ok | 224 | - | 108-345 | 763 | 0 | <0.1 | 0 | 818 | 885 |  |
| geneExpression | tour | 1m | ok | 215 | - | 190-221 | - | - | <0.1 | 0 | 834 | 880 |  |
| geneExpression.gene | action | 1m | ok | 622 | - | 441-658 | 771 | 0 | 5.5 | 0 | 956 | 1,046 | 0610007P14Rik |
| geneExpression.genes12 | action | 1m | ok | 817 | - | 645-856 | 643 | 0 | 10.5 | 0 | 1,086 | 1,066 | 0610007P14Rik 0610009B22Rik 0610009L18Rik 0610009O20Rik 0610010F05Rik 0610010K14Rik 0610011F06Rik 0610012D04Rik 0610012G03Rik 0610025J13Rik 0610030E20Rik 0610031O16Rik |
| trajectory | cold | 1m | ok | 341 | - | 240-496 | 871 | 0 | 5.1 | 243 | 983 | 900 |  |
| trajectory | tour | 1m | ok | 363 | - | 245-490 | - | - | 5.1 | 107 | 879 | 979 |  |
| trajectory.colour_by | action | 1m | ok | 14 | - | 9-211 | 314 | 0 | 5.1 | 0 | 1,061 | 992 | state |
| color_management | cold | 1m | ok | 140 | - | 133-289 | 307 | 231 | <0.1 | 0 | 765 | 629 |  |
| color_management | tour | 1m | ok | 123 | - | 106-298 | - | - | <0.1 | 0 | 866 | 970 |  |
| geneIdConversion | cold | 1m | ok | 152 | - | 139-273 | 365 | 0 | 0.3 | 0 | 758 | 624 |  |
| geneIdConversion | tour | 1m | ok | 250 | - | 122-539 | - | - | 0.3 | 0 | 879 | 946 |  |
| about | cold | 1m | ok | 128 | - | 107-143 | 170 | 0 | <0.1 | 0 | 725 | 630 |  |
| about | tour | 1m | ok | 128 | - | 110-254 | 0 | - | <0.1 | 0 | 783 | 877 |  |
| immune_repertoire | cold | ren | ok | 627 | - | 508-717 | 875 | 0 | 2.6 | 5 | 904 | 884 |  |
| immune_repertoire.tab | action | ren | ok | 742 | - | 392-1,081 | 663 | 0 | 0.2 | 0 | 933 | 1,144 | Abundance |
| hla_tcr_motifs | cold | ren | ok | 567 | - | 505-687 | 923 | 183 | <0.1 | 377 | 815 | 664 |  |
| hla_tcr_motifs.colour_by | action | ren | ok | 10 | - | 9-14 | 122 | 0 | <0.1 | 0 | 812 | 684 | major_type |
| extra_material | cold | ren | ok | 482 | - | 300-699 | 621 | 0 | <0.1 | 375 | 799 | 666 |  |
| extra_material.content | action | ren | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| spatial | cold | cosmx | ok | 784 | - | 650-908 | 1,030 | 0 | 0.1 | 347 | 933 | 771 |  |
| spatial.section | action | cosmx | ok | 134 | - | 124-152 | 437 | 0 | 0.1 | 0 | 1,031 | 782 | spatial_projection_sample=Lung5_Rep2 |
| markerGenes | cold | example | ok | 382 | - | 294-512 | 467 | 220 | <0.1 | 31 | 581 | 643 |  |
| markerGenes.table | action | example | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| mostExpressedGenes | cold | example | ok | 473 | - | 309-515 | 531 | 14 | <0.1 | 32 | 598 | 647 |  |
| mostExpressedGenes.group | action | example | ok | 162 | - | 151-304 | 330 | 0 | <0.1 | 0 | 657 | 645 | seurat_clusters |
| enrichedPathways | cold | example | ok | 499 | - | 463-539 | 637 | 0 | <0.1 | 31 | 605 | 648 |  |
| enrichedPathways.table | action | example | ok | 268 | - | 161-295 | 2,381 | 1,379 | <0.1 | 0 | 645 | 655 | enriched_pathways_selected_method=cerebro_GSVA |
| trekker | cold | demo_trekker | ok | 136 | - | 11-169 | 2,854 | 2,850 | 0.1 | 0 | 564 | 654 |  |
| trekker.colour_by | action | demo_trekker | ok | 10 | - | 10-14 | 0 | 0 | 0.1 | 0 | 499 | 649 | cluster |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 84 | 1,113 | 1,079 | 0.5 |
| ren | 21 | 935 | 1,157 | 0.5 |
| cosmx | 7 | 1,034 | 811 | 0.5 |
| example | 21 | 657 | 685 | 0.5 |
| demo_trekker | 7 | 579 | 692 | 0.5 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| 1m | read_crb | 2,220 | ok |
| 1m | cell_names | 3,560 | ok |
| 1m | metadata | 0 | ok |
| 1m | projection | 0 | ok |
| 1m | gene_row_first | 40 | ok |
| 1m | gene_row_repeat | 60 | ok |
| 1m | gene_block_12 | 20 | ok |
| 1m | mean_expression_12 | 610 | ok |
| 1m | cells_10pct_genes_12 | 270 | ok |
| 1m | linked_bundle_build | 560 | ok |
| 1m | linked_bundle_json | 4,700 | ok |
| ren | read_crb | 1,860 | ok |
| ren | cell_names | 3,320 | ok |
| ren | metadata | 0 | ok |
| ren | projection | 0 | ok |
| ren | gene_row_first | 30 | ok |
| ren | gene_row_repeat | 50 | ok |
| ren | gene_block_12 | 20 | ok |
| ren | mean_expression_12 | 1,080 | ok |
| ren | cells_10pct_genes_12 | 200 | ok |
| ren | linked_bundle_build | 5,750 | ok |
| ren | linked_bundle_json | 6,070 | ok |
| cosmx | read_crb | 910 | ok |
| cosmx | cell_names | 2,620 | ok |
| cosmx | metadata | 0 | ok |
| cosmx | projection | 0 | ok |
| cosmx | gene_row_first | 30 | ok |
| cosmx | gene_row_repeat | 30 | ok |
| cosmx | gene_block_12 | 10 | ok |
| cosmx | mean_expression_12 | 290 | ok |
| cosmx | cells_10pct_genes_12 | 180 | ok |
| cosmx | linked_bundle_build | 1,230 | ok |
| cosmx | linked_bundle_json | 4,610 | ok |
| example | read_crb | 180 | ok |
| example | cell_names | 390 | ok |
| example | metadata | 0 | ok |
| example | projection | 0 | ok |
| example | gene_row_first | 0 | ok |
| example | gene_row_repeat | 10 | ok |
| example | gene_block_12 | 0 | ok |
| example | mean_expression_12 | 10 | ok |
| example | cells_10pct_genes_12 | 0 | ok |
| example | linked_bundle_build | 0 | ok |
| example | linked_bundle_json | 20 | ok |
| demo_trekker | read_crb | 190 | ok |
| demo_trekker | cell_names | 390 | ok |
| demo_trekker | metadata | 0 | ok |
| demo_trekker | projection | 0 | ok |
| demo_trekker | gene_row_first | 0 | ok |
| demo_trekker | gene_row_repeat | 20 | ok |
| demo_trekker | gene_block_12 | 0 | ok |
| demo_trekker | mean_expression_12 | 10 | ok |
| demo_trekker | cells_10pct_genes_12 | 0 | ok |
| demo_trekker | linked_bundle_build | 0 | ok |
| demo_trekker | linked_bundle_json | 30 | ok |

