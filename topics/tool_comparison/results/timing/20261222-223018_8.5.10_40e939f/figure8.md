# Figure 8 and Table S5 | CerebroNexus v8.5.10

Medians [min–max]. Each tool had five paired starts and one 20-gene session. Queries include genes 2–20. Memory sums the server and browser peaks within each first start.

The initial run started on 22 December 2026 at 22:30:18 local time and was interrupted during Vitessce at 1.3M. After removing trailing null bytes, the harness resumed and repeated that entire group. The manifest start time and busy counter refer to the resumed process.

| Cells | Tool | First start (s) | Restart (s) | Query (s) | Peak (GiB) |
|---|---|---|---|---|---|
| 100k | cerebronexus_embedded | 6.682 [6.320–6.917] | 4.351 [4.190–4.657] | 1.289 [0.895–2.065] | 7.583 [7.326–7.613] |
| 100k | cerebronexus_h5 | 2.531 [2.355–2.677] | 2.512 [2.372–2.572] | 0.898 [0.552–1.352] | 1.085 [1.081–1.102] |
| 100k | shinycell | 5.828 [5.130–6.061] | 5.784 [5.709–5.964] | 1.548 [1.463–1.990] | 1.166 [1.158–1.169] |
| 100k | isee | 21.672 [21.514–22.088] | 21.766 [21.403–21.859] | 2.261 [2.114–2.883] | 4.620 [4.571–4.631] |
| 100k | cellxgene | 6.487 [6.413–6.754] | 6.523 [6.411–6.702] | 0.748 [0.689–0.872] | 2.412 [2.405–2.413] |
| 100k | vitessce | 1.944 [1.651–2.258] | 2.038 [1.887–2.123] | 0.649 [0.599–0.688] | 0.934 [0.927–0.936] |
| 1.3M | cerebronexus_h5 | 2.993 [2.539–3.160] | 2.622 [2.472–2.708] | 1.217 [0.704–1.487] | 1.661 [1.636–1.686] |
| 1.3M | cellxgene | 25.645 [25.361–29.888] | 25.656 [25.532–26.718] | 11.722 [0.925–16.629] | 40.449 [40.292–40.621] |
| 1.3M | vitessce | 18.018 [16.701–26.492] | 17.911 [16.830–20.093] | 3.626 [3.420–3.749] | 2.161 [2.143–2.232] |

Embedded, ShinyCell and iSEE exceeded the dgCMatrix nonzero limit at 1.3M.

## Competitor median divided by HDF5 median (dimensionless)

Values above one favour HDF5.

| Cells | Tool | First start | Restart | Query | Peak |
|---|---|---|---|---|---|
| 100k | cellxgene | 2.56× | 2.60× | 0.83× | 2.22× |
| 100k | vitessce | 0.77× | 0.81× | 0.72× | 0.86× |
| 1.3M | cellxgene | 8.57× | 9.79× | 9.63× | 24.35× |
| 1.3M | vitessce | 6.02× | 6.83× | 2.98× | 1.30× |

## Historical v1 medians for the same release (1 December 2026)

Protocol and run conditions differ. Changes cannot be attributed solely to the fixes.

| Cells | Tool | First start (s) | Restart (s) | Query (s) | Peak (GiB) |
|---|---|---|---|---|---|
| 100k | cerebronexus_embedded | 11.266 | 5.480 | 1.682 | 7.230 |
| 100k | cerebronexus_h5 | 4.405 | 3.064 | 1.033 | 1.091 |
| 100k | shinycell | 9.862 | 9.931 | 2.043 | 1.174 |
| 100k | isee | 35.695 | 35.532 | 3.344 | 4.616 |
| 100k | cellxgene | 11.495 | 11.439 | 2.002 | 2.405 |
| 100k | vitessce | 2.321 | 2.252 | 2.458 | 0.917 |
| 1.3M | cerebronexus_h5 | 4.862 | 2.907 | 1.613 | 1.790 |
| 1.3M | cellxgene | 32.825 | 32.721 | 16.474 | 40.283 |
| 1.3M | vitessce | 16.661 | 16.510 | 4.940 | 2.222 |

## Interpretation for the manuscript

Six of ten Vitessce starts at 1.3M recorded CPU load at or above 15% after the idle wait. No other group did. All observations are included. Background load may have increased the Vitessce start times. The harness busy counter also includes the wait before building.

**Abstract.** At 1.3 million cells, CerebroNexus HDF5 had a median first-start time of 2.99 s and a median subsequent gene query time of 1.22 s, compared with 18.02 s and 3.63 s for Vitessce and 25.65 s and 11.72 s for cellxgene.

**Results.** At 100,000 cells, Vitessce had the lowest median values for all four metrics. Median query times were 0.649 s for Vitessce, 0.748 s for cellxgene and 0.898 s for CerebroNexus HDF5. At 1.3 million cells, Vitessce and cellxgene took 2.98 and 9.63 times as long per subsequent query as HDF5, respectively. Their combined peak memory estimates were 1.30 and 24.35 times the HDF5 estimate. Background CPU load during six Vitessce launches limits the precision of the startup comparison.
