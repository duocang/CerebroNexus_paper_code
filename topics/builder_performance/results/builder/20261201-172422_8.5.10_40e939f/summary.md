# Builder performance: CerebroNexus 8.5.10

Run `20261201-172422_8.5.10_40e939f`: revision `v8.5.10` (40e939f9f467), 5 round(s), 25 session(s), 0 failed.
Contract `builder-perf-v2`. Fixtures: meta60.rds, meta_import.rds, cells100k.rds. Machine: NUIOI, Microsoft Windows 11 Pro 10.0.26300, 12th Gen Intel(R) Core(TM) i9-12900K.

Medians over the rounds that finished. Times in milliseconds (`edit_ms`, `reduce_ms`) or seconds (the rest); `peak_mib` is the peak memory of the worker, `out_mib` the size of what it wrote.

| scenario | rounds | ok_rounds | edit_ms | reduce_ms | import_s | freeze_s | build_s | rebuild_s | export_s | cpu_s | peak_mib | out_mib |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| build_embedded | 5 | 5 | - | - | 38.8 | 0.1 | 7.6 | - | - | 76.6 | 8,671.8 | 379.8 |
| build_h5 | 5 | 5 | - | - | 37.4 | 0.1 | 72.6 | 13.1 | - | 152.7 | 11,803.7 | 1,482.9 |
| edit | 5 | 5 | 39 | 36 | - | - | - | - | - | 26.0 | 594.4 | - |
| export_h5 | 5 | 5 | - | - | - | - | - | - | 36.7 | 66.1 | 11,741.9 | 2,272.8 |
| import | 5 | 5 | - | - | 7.0 | - | - | - | - | 29.0 | 857.7 | - |

## Equivalence checks

| check | result | detail |
|---|---|---|
| sidecar_config_change_same_matrix | pass | matrix after a configuration change, offered the earlier sidecar vs offered nothing |
| sidecar_changed_matrix_rewritten | pass | a changed matrix, offered the sidecar of the old one: the result holds the new matrix, not the old |
| sidecar_wrong_md5_rewritten | pass | an offered sidecar whose MD5 does not match: the matrix is written again |
| sidecar_missing_rewritten | pass | an offered sidecar that does not exist: the matrix is written again |
| h5_content_digest | pass | digest eb69662063f42f6b33281a4207ef7808 over 6 datasets |

