# Figure 8 and Table S5 | CerebroNexus v8.5.10

Medians [min–max]. Each tool had five paired starts and one 20-gene session. Queries include genes 2–20. Memory sums the server and browser peaks within each first start.

The original run began on 22 December 2026 at 22:30:18 local time. The manifest retains the original resume timestamps. A separate run on 23 December replaced only Vitessce at 1.3M. Its timestamps and harness commit are listed separately in the manifest. The busy counter covers the replacement run.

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
| 1.3M | vitessce | 14.244 [12.855–14.700] | 14.317 [14.212–15.475] | 3.663 [3.562–3.929] | 2.230 [2.211–2.333] |

Embedded, ShinyCell and iSEE exceeded the dgCMatrix nonzero limit at 1.3M.

## Competitor median divided by HDF5 median (dimensionless)

Values above one favour HDF5.

| Cells | Tool | First start | Restart | Query | Peak |
|---|---|---|---|---|---|
| 100k | cellxgene | 2.56× | 2.60× | 0.83× | 2.22× |
| 100k | vitessce | 0.77× | 0.81× | 0.72× | 0.86× |
| 1.3M | cellxgene | 8.57× | 9.79× | 9.63× | 24.35× |
| 1.3M | vitessce | 4.76× | 5.46× | 3.01× | 1.34× |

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

Before each Vitessce launch at 1.3M, the harness required three consecutive one-second CPU readings below 15% with no time limit. The final readings ranged from 3.5% to 7.4% across the ten launches.

**Abstract.** At 1.3 million cells, CerebroNexus HDF5 had a median first-start time of 2.99 s and a median subsequent gene query time of 1.22 s, compared with 14.24 s and 3.66 s for Vitessce and 25.65 s and 11.72 s for cellxgene.

**Results.** At 100,000 cells, Vitessce had the lowest median values for all four metrics. Median query times were 0.649 s for Vitessce, 0.748 s for cellxgene and 0.898 s for CerebroNexus HDF5. At 1.3 million cells, Vitessce and cellxgene took 3.01 and 9.63 times as long per subsequent query as HDF5, respectively. Their combined peak memory estimates were 1.34 and 24.35 times the HDF5 estimate.
