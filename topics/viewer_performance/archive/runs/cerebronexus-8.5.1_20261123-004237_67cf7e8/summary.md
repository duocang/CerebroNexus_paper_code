# Viewer performance: CerebroNexus 8.5.1

- Run: `cerebronexus-8.5.1_20261123-004237_67cf7e8`
- Revision: 67cf7e890 (`67cf7e890217`)
- Rounds: 7; sessions: 154, failed twice: 0
- Datasets: 1m, ren, cosmx, allen, example, demo_trekker
- Machine: NUIOI; Microsoft Windows 11 专业版 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); no webgpu | ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.4.10_20261123-004237_c5eb18a` (this run is the candidate), session by session in turn
- Host before the sessions: median 4.0 % CPU, at most 11.4 %; waited 18 s in all

## Problems

- the Viewer Pack of 1m is not current for this revision: its pages take another path than with a Pack this revision built (1m: invalid: CRB could not be read)
- not finished in every round: loadData, loadData.switch, loadData.switch_back, overview, overview (first_start), overview (first_plot), overview.colour_by, overview.zoom, overview.lasso, coordinated_views, coordinated_views.colour_by, groups, groups.group, groups.plot_type, groups.percent, geneExpression, geneExpression.gene, geneExpression.genes12, trajectory, trajectory.colour_by, color_management, geneIdConversion, about

## Pages and actions

Medians over the rounds that finished. Visual = click to the last frame that changes (the KPI); range = fastest and slowest round.
On the `first_start` and `first_plot` rows both times run from Chrome's navigation to the Viewer instead of from a click: First plot = to the first frame that shows the projection, Visual = to the last frame that changes. `first_start`: the server's cache directory was emptied before the session; `first_plot`: it held what earlier sessions left.

| Page | Visit | Dataset | Status | Visual (ms) | First plot (ms) | Range (ms) | Server busy (ms) | Trail (ms) | Largest msg (MB) | Loader (ms) | R peak (MiB) | Chrome peak (MiB) | Value |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| loadData | initial | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| loadData.switch | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| loadData.switch_back | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| overview | cold | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| overview | first_start | 1m | timeout (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| overview | first_plot | 1m | timeout (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| overview.colour_by | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| overview.zoom | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| overview.lasso | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| coordinated_views | cold | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| coordinated_views | tour | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| coordinated_views.colour_by | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| groups | cold | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| groups | tour | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| groups.group | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| groups.plot_type | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| groups.percent | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| geneExpression | cold | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| geneExpression | tour | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| geneExpression.gene | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| geneExpression.genes12 | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| trajectory | cold | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| trajectory | tour | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| trajectory.colour_by | action | 1m | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| color_management | cold | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| color_management | tour | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| geneIdConversion | cold | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| geneIdConversion | tour | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| about | cold | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| about | tour | 1m | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| immune_repertoire | cold | ren | ok | 1,217 | - | 1,068-1,234 | 3,541 | 1,452 | <0.1 | 0 | 716 | 920 |  |
| immune_repertoire.tab | action | ren | ok | 332 | - | 255-383 | 1,480 | 340 | <0.1 | 0 | 605 | 897 | Abundance |
| hla_tcr_motifs | cold | ren | ok | 577 | - | 422-712 | 1,250 | 0 | <0.1 | 105 | 605 | 793 |  |
| hla_tcr_motifs.colour_by | action | ren | ok | 127 | - | 25-132 | 414 | 394 | <0.1 | 0 | 602 | 805 | major_type |
| extra_material | cold | ren | ok | 906 | - | 782-972 | 2,160 | 565 | <0.1 | 353 | 606 | 731 |  |
| extra_material.content | action | ren | ok | 248 | - | 226-330 | 469 | 0 | <0.1 | 0 | 604 | 727 | extra_material_table_number_formatting=off |
| spatial | cold | cosmx | ok | 1,598 | - | 1,567-1,869 | 3,176 | 0 | <0.1 | 1,212 | 795 | 818 |  |
| spatial.section | action | cosmx | ok | 13 | - | 9-16 | 3,809 | 4,603 | <0.1 | 0 | 757 | 802 | spatial_projection_sample=Lung5_Rep2 |
| spatial_grid | cold | allen | ok | 3,059 | - | 2,057-9,699 | 6,624 | 351 | 0.1 | 2,578 | 1,493 | 1,070 |  |
| spatial_grid.all_sections | action | allen | ok | 2,784 | - | 2,603-3,565 | 6,961 | 2,678 | 5.3 | 0 | 2,370 | 2,100 | 59 |
| spatial_grid.gene_mode | action | allen | ok | 1,300 | - | 1,156-1,488 | 1,952 | 0 | 3.9 | 0 | 2,368 | 2,139 | ImageFeaturePlot |
| spatial_grid.gene | action | allen | ok | 2,340 | - | 1,828-3,460 | 2,985 | 0 | 22.5 | 0 | 2,648 | 2,369 | 2900052N01Rik |
| coordinated_views_sections | cold | allen | ok | 10,433 | - | 9,211-11,350 | 12,368 | 1,325 | 16.0 | 9,737 | 2,370 | 1,529 |  |
| coordinated_views_sections.gene_mode | action | allen | ok | 392 | - | 384-406 | 854 | 0 | <0.1 | 0 | 1,728 | 1,593 | __gene__ |
| coordinated_views_sections.gene | action | allen | ok | 942 | - | 910-1,647 | 2,377 | 0 | 9.9 | 0 | 2,115 | 1,787 | 2900052N01Rik |
| markerGenes | cold | example | ok | 658 | - | 500-695 | 2,955 | 1,510 | <0.1 | 8 | 626 | 710 |  |
| markerGenes.table | action | example | ok | 308 | - | 198-359 | 808 | 0 | <0.1 | 0 | 623 | 702 | marker_genes_table_select_group_level=1 |
| mostExpressedGenes | cold | example | ok | 481 | - | 385-611 | 3,186 | 1,948 | <0.1 | 0 | 626 | 691 |  |
| mostExpressedGenes.group | action | example | ok | 371 | - | 336-462 | 507 | 0 | <0.1 | 0 | 623 | 687 | seurat_clusters |
| enrichedPathways | cold | example | ok | 736 | - | 577-840 | 864 | 181 | <0.1 | 0 | 627 | 712 |  |
| enrichedPathways.table | action | example | ok | 126 | - | 111-159 | 1,186 | 97 | <0.1 | 0 | 621 | 709 | enriched_pathways_selected_method=cerebro_GSVA |
| trekker | cold | demo_trekker | ok | 308 | - | 288-325 | 1,823 | 695 | 0.1 | 0 | 610 | 702 |  |
| trekker.colour_by | action | demo_trekker | ok | 14 | - | 10-15 | 0 | 0 | 0.1 | 0 | 611 | 691 | cluster |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 84 | 1,023 | 746 | 0.6 |
| ren | 21 | 717 | 950 | 0.6 |
| cosmx | 7 | 803 | 833 | 0.6 |
| allen | 14 | 2,779 | 2,418 | 0.6 |
| example | 21 | 635 | 730 | 0.6 |
| demo_trekker | 7 | 615 | 718 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| ren | read_crb | 1,760 | ok |
| ren | cell_names | 5,000 | ok |
| ren | metadata | 0 | ok |
| ren | projection | 0 | ok |
| ren | gene_row_first | 50 | ok |
| ren | gene_row_repeat | 80 | ok |
| ren | gene_block_12 | 30 | ok |
| ren | mean_expression_12 | 1,660 | ok |
| ren | cells_10pct_genes_12 | 320 | ok |
| ren | linked_bundle_build | 9,140 | ok |
| ren | linked_bundle_json | 9,440 | ok |
| cosmx | read_crb | 710 | ok |
| cosmx | cell_names | 3,060 | ok |
| cosmx | metadata | 10 | ok |
| cosmx | projection | 0 | ok |
| cosmx | gene_row_first | 30 | ok |
| cosmx | gene_row_repeat | 50 | ok |
| cosmx | gene_block_12 | 30 | ok |
| cosmx | mean_expression_12 | 420 | ok |
| cosmx | cells_10pct_genes_12 | 240 | ok |
| cosmx | linked_bundle_build | 1,450 | ok |
| cosmx | linked_bundle_json | 6,840 | ok |
| allen | read_crb | 6,280 | ok |
| allen | cell_names | 7,780 | ok |
| allen | metadata | 0 | ok |
| allen | projection | 0 | ok |
| allen | gene_row_first | 510 | ok |
| allen | gene_row_repeat | 550 | ok |
| allen | gene_block_12 | 50 | ok |
| allen | mean_expression_12 | 8,390 | ok |
| allen | cells_10pct_genes_12 | 1,880 | ok |
| allen | linked_bundle_build | 36,720 | ok |
| allen | linked_bundle_json | - | error |
| example | read_crb | 600 | ok |
| example | cell_names | 0 | ok |
| example | metadata | 0 | ok |
| example | projection | 0 | ok |
| example | gene_row_first | 0 | ok |
| example | gene_row_repeat | 20 | ok |
| example | gene_block_12 | 0 | ok |
| example | mean_expression_12 | 10 | ok |
| example | cells_10pct_genes_12 | 0 | ok |
| example | linked_bundle_build | 0 | ok |
| example | linked_bundle_json | 10 | ok |
| demo_trekker | read_crb | 590 | ok |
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

