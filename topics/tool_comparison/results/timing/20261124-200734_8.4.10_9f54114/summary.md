# Tool comparison

Medians over the runs that finished. First start = launching the server to the first plot, empty cache; Again = the same app started once more. Genes = the gesture that colours the plot by a gene to the last frame that changes (gene 1 first, nothing warm). Rows: `builds.tsv`, `starts.tsv`, `genes.tsv`.

| Cells | Tool | Build s | Artifact GiB | First start s | Again s | Server GiB | Browser GiB | Gene 1 s | Genes 2+ s | ok starts | ok genes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 5,000 | CerebroNexus (embedded) | 8.7 | 0.02 | 4.01 | 1.89 | 0.70 | 0.72 | 1.58 | 1.40 | 4/4 | 3/3 |
| 5,000 | CerebroNexus (HDF5) | 10.5 | 0.05 | 3.31 | 2.58 | 0.32 | 0.72 | 1.52 | 1.28 | 4/4 | 3/3 |
| 5,000 | ShinyCell | 16.7 | 0.05 | 7.57 | 6.41 | 0.47 | 0.67 | 1.55 | 1.35 | 4/4 | 3/3 |
| 5,000 | iSEE | 8.0 | 0.12 | 15.61 | 15.61 | 1.36 | 0.75 | 2.26 | 1.92 | 4/4 | 3/3 |
| 5,000 | cellxgene | - | 0.08 | 13.81 | 7.81 | 0.32 | 0.62 | 1.89 | 1.92 | 4/4 | 3/3 |
| 5,000 | Vitessce | 4.8 | 0.04 | 1.80 | 1.90 | 0.03 | 0.73 | 2.21 | 1.79 | 4/4 | 3/3 |
