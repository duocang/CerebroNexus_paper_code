# Viewer performance: CerebroNexus 8.4.10

- Run: `cerebronexus-8.4.10_20261123-004237_c5eb18a`
- Revision: c5eb18a9b (`c5eb18a9b7b1`)
- Rounds: 7; sessions: 154, failed twice: 0
- Datasets: 1m, ren, cosmx, allen, example, demo_trekker
- Machine: NUIOI; Microsoft Windows 11 专业版 10.0.26300; 12th Gen Intel(R) Core(TM) i9-12900K
- R version 4.6.1 (2026-06-24 ucrt); Chrome/158.0.8127.36, drawn by ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); no webgpu | ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 (0x00002882) Direct3D11 vs_5_0 ps_5_0, D3D11); webgpu
- Frames: screenshot (`PERF_CAPTURE`; runs with different modes are not comparable)
- Measured together with `cerebronexus-8.5.1_20261123-004237_67cf7e8` (this run is the baseline), session by session in turn
- Host before the sessions: median 4.3 % CPU, at most 12.7 %; waited 22 s in all

## Problems

- the Viewer Pack of 1m is not current for this revision: its pages take another path than with a Pack this revision built (1m: invalid: CRB could not be read)
- not finished in every round: loadData, loadData.switch, loadData.switch_back, overview, overview (first_start), overview (first_plot), overview.colour_by, overview.zoom, overview.lasso, coordinated_views, coordinated_views.colour_by, groups, groups.group, groups.plot_type, groups.percent, geneExpression, geneExpression.gene, geneExpression.genes12, trajectory, trajectory.colour_by, color_management, geneIdConversion, about, spatial_grid, spatial_grid.all_sections, spatial_grid.gene_mode, spatial_grid.gene, coordinated_views_sections, coordinated_views_sections.gene_mode, coordinated_views_sections.gene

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
| immune_repertoire | cold | ren | ok | 1,091 | - | 1,006-1,339 | 3,543 | 1,454 | <0.1 | 4 | 683 | 921 |  |
| immune_repertoire.tab | action | ren | ok | 389 | - | 362-444 | 1,300 | 155 | <0.1 | 0 | 683 | 877 | Abundance |
| hla_tcr_motifs | cold | ren | ok | 694 | - | 414-746 | 2,568 | 954 | <0.1 | 89 | 572 | 760 |  |
| hla_tcr_motifs.colour_by | action | ren | ok | 124 | - | 16-138 | 332 | 0 | <0.1 | 0 | 569 | 780 | major_type |
| extra_material | cold | ren | ok | 856 | - | 627-1,058 | 2,016 | 318 | <0.1 | 367 | 572 | 717 |  |
| extra_material.content | action | ren | ok | 261 | - | 225-285 | 422 | 0 | <0.1 | 0 | 570 | 719 | extra_material_table_number_formatting=off |
| spatial | cold | cosmx | ok | 1,979 | - | 1,698-2,327 | 4,131 | 585 | <0.1 | 1,581 | 676 | 812 |  |
| spatial.section | action | cosmx | ok | 357 | - | 263-460 | 2,054 | 843 | <0.1 | 0 | 748 | 786 | spatial_projection_sample=Lung5_Rep2 |
| spatial_grid | cold | allen | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| spatial_grid.all_sections | action | allen | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| spatial_grid.gene_mode | action | allen | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| spatial_grid.gene | action | allen | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| coordinated_views_sections | cold | allen | error (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| coordinated_views_sections.gene_mode | action | allen | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| coordinated_views_sections.gene | action | allen | unavailable (0/7 ok) | - | - | - | - | - | - | - | - | - |  |
| markerGenes | cold | example | ok | 500 | - | 420-912 | 1,185 | 0 | <0.1 | 10 | 612 | 704 |  |
| markerGenes.table | action | example | ok | 247 | - | 190-395 | 432 | 0 | <0.1 | 0 | 608 | 706 | marker_genes_table_select_group_level=1 |
| mostExpressedGenes | cold | example | ok | 478 | - | 459-728 | 1,021 | 191 | <0.1 | 0 | 611 | 684 |  |
| mostExpressedGenes.group | action | example | ok | 367 | - | 302-506 | 523 | 0 | <0.1 | 0 | 608 | 685 | seurat_clusters |
| enrichedPathways | cold | example | ok | 798 | - | 716-961 | 1,561 | 76 | <0.1 | 0 | 612 | 706 |  |
| enrichedPathways.table | action | example | ok | 112 | - | 107-169 | 259 | 0 | <0.1 | 0 | 607 | 703 | enriched_pathways_selected_method=cerebro_GSVA |
| trekker | cold | demo_trekker | ok | 307 | - | 179-319 | 1,339 | 388 | 0.1 | 0 | 588 | 702 |  |
| trekker.colour_by | action | demo_trekker | ok | 13 | - | 12-14 | 1,096 | 374 | 0.1 | 0 | 590 | 694 | cluster |

## Memory per dataset

Largest peak of any session on the dataset (R server tree, Chrome tree) and the median server start.

| Dataset | Sessions | R peak (MiB) | Chrome peak (MiB) | Server start (s) |
|---|---|---|---|---|
| 1m | 84 | 1,017 | 761 | 0.6 |
| ren | 21 | 705 | 959 | 0.6 |
| cosmx | 7 | 796 | 847 | 0.6 |
| allen | 14 | 2,811 | 720 | 0.6 |
| example | 21 | 627 | 718 | 0.6 |
| demo_trekker | 7 | 603 | 706 | 0.6 |

## Server steps

The R work behind the pages, without a browser (one fresh R process per dataset and round).

| Dataset | Step | Time (ms) | Status |
|---|---|---|---|
| ren | read_crb | 1,800 | ok |
| ren | cell_names | 5,020 | ok |
| ren | metadata | 0 | ok |
| ren | projection | 0 | ok |
| ren | gene_row_first | 50 | ok |
| ren | gene_row_repeat | 80 | ok |
| ren | gene_block_12 | 30 | ok |
| ren | mean_expression_12 | 1,670 | ok |
| ren | cells_10pct_genes_12 | 310 | ok |
| ren | linked_bundle_build | 9,280 | ok |
| ren | linked_bundle_json | 9,360 | ok |
| cosmx | read_crb | 770 | ok |
| cosmx | cell_names | 3,140 | ok |
| cosmx | metadata | 10 | ok |
| cosmx | projection | 0 | ok |
| cosmx | gene_row_first | 20 | ok |
| cosmx | gene_row_repeat | 40 | ok |
| cosmx | gene_block_12 | 30 | ok |
| cosmx | mean_expression_12 | 420 | ok |
| cosmx | cells_10pct_genes_12 | 230 | ok |
| cosmx | linked_bundle_build | 1,610 | ok |
| cosmx | linked_bundle_json | 6,720 | ok |
| allen | read_crb | 6,250 | ok |
| allen | cell_names | 7,760 | ok |
| allen | metadata | 0 | ok |
| allen | projection | 0 | ok |
| allen | gene_row_first | 520 | ok |
| allen | gene_row_repeat | 550 | ok |
| allen | gene_block_12 | 40 | ok |
| allen | mean_expression_12 | 8,340 | ok |
| allen | cells_10pct_genes_12 | 1,880 | ok |
| allen | linked_bundle_build | 38,080 | ok |
| allen | linked_bundle_json | - | error |
| example | read_crb | 590 | ok |
| example | cell_names | 0 | ok |
| example | metadata | 0 | ok |
| example | projection | 0 | ok |
| example | gene_row_first | 0 | ok |
| example | gene_row_repeat | 20 | ok |
| example | gene_block_12 | 0 | ok |
| example | mean_expression_12 | 0 | ok |
| example | cells_10pct_genes_12 | 0 | ok |
| example | linked_bundle_build | 10 | ok |
| example | linked_bundle_json | 10 | ok |
| demo_trekker | read_crb | 590 | ok |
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

