# Figure 8 and Table S5 | CerebroNexus v8.5.10

Medians [min–max]. Each tool had five paired starts and one 20-gene session. Queries include genes 2–20. Memory sums the server and browser peaks within each first start.

| Cells | Tool | First start (s) | Restart (s) | Query (s) | Peak (GiB) |
|---|---|---|---|---|---|
| 100k | CerebroNexus (embedded) | 6.682 [6.320–6.917] | 4.351 [4.190–4.657] | 1.289 [0.895–2.065] | 7.583 [7.326–7.613] |
| 100k | CerebroNexus (HDF5) | 2.531 [2.355–2.677] | 2.512 [2.372–2.572] | 0.898 [0.552–1.352] | 1.085 [1.081–1.102] |
| 100k | ShinyCell | 5.828 [5.130–6.061] | 5.784 [5.709–5.964] | 1.548 [1.463–1.990] | 1.166 [1.158–1.169] |
| 100k | iSEE | 21.672 [21.514–22.088] | 21.766 [21.403–21.859] | 2.261 [2.114–2.883] | 4.620 [4.571–4.631] |
| 100k | cellxgene | 6.487 [6.413–6.754] | 6.523 [6.411–6.702] | 0.748 [0.689–0.872] | 2.412 [2.405–2.413] |
| 100k | Vitessce | 1.944 [1.651–2.258] | 2.038 [1.887–2.123] | 0.649 [0.599–0.688] | 0.934 [0.927–0.936] |
| 1.3M | CerebroNexus (HDF5) | 2.993 [2.539–3.160] | 2.622 [2.472–2.708] | 1.217 [0.704–1.487] | 1.661 [1.636–1.686] |
| 1.3M | cellxgene | 25.645 [25.361–29.888] | 25.656 [25.532–26.718] | 11.722 [0.925–16.629] | 40.449 [40.292–40.621] |
| 1.3M | Vitessce | 14.244 [12.855–14.700] | 14.317 [14.212–15.475] | 3.663 [3.562–3.929] | 2.230 [2.211–2.333] |

Embedded, ShinyCell and iSEE exceeded the dgCMatrix nonzero limit at 1.3M.

## Competitor median divided by HDF5 median (dimensionless)

Values above one favour HDF5.

| Cells | Tool | First start | Restart | Query | Peak |
|---|---|---|---|---|---|
| 100k | cellxgene | 2.56× | 2.60× | 0.83× | 2.22× |
| 100k | Vitessce | 0.77× | 0.81× | 0.72× | 0.86× |
| 1.3M | cellxgene | 8.57× | 9.79× | 9.63× | 24.35× |
| 1.3M | Vitessce | 4.76× | 5.46× | 3.01× | 1.34× |
