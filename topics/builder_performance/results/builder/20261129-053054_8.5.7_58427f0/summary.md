# Builder performance: CerebroNexus 8.5.7

Run `cerebronexus-8.5.7_20261129-053054_58427f0`: revision `58427f08ee3cfd9bb03024d46aef222faa797a24` (58427f08ee3c), 5 round(s), 25 session(s), 0 failed.
Contract `builder-perf-v2`. Fixtures: meta60.rds, meta_import.rds, cells100k.rds. Machine: NUIOI, Microsoft Windows 11 Pro 10.0.26300, 12th Gen Intel(R) Core(TM) i9-12900K.

Medians over the rounds that finished. Times in milliseconds (`edit_ms`, `reduce_ms`) or seconds (the rest); `peak_mib` is the peak memory of the worker, `out_mib` the size of what it wrote.

| scenario | rounds | ok_rounds | edit_ms | reduce_ms | import_s | freeze_s | build_s | rebuild_s | export_s | cpu_s | peak_mib | out_mib |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| build_embedded | 5 | 5 | - | - | 24.9 | 0 | 5.6 | - | - | 53.1 | 9,003.7 | 379.3 |
| build_h5 | 5 | 5 | - | - | 24.6 | 0 | 42.5 | 8.1 | - | 96.5 | 11,773.0 | 1,482.9 |
| edit | 5 | 5 | 23 | 22 | - | - | - | - | - | 17.3 | 595.2 | - |
| export_h5 | 5 | 5 | - | - | - | - | - | - | 19.7 | 40.2 | 11,740.5 | 2,272.8 |
| import | 5 | 5 | - | - | 4.3 | - | - | - | - | 19.2 | 818.6 | - |

## Equivalence checks

| check | result | detail |
|---|---|---|
| sidecar_config_change_same_matrix | pass | matrix after a configuration change, offered the earlier sidecar vs offered nothing |
| sidecar_changed_matrix_rewritten | pass | a changed matrix, offered the sidecar of the old one: the result holds the new matrix, not the old |
| sidecar_wrong_md5_rewritten | pass | an offered sidecar whose MD5 does not match: the matrix is written again |
| sidecar_missing_rewritten | pass | an offered sidecar that does not exist: the matrix is written again |
| h5_content_digest | pass | digest eb69662063f42f6b33281a4207ef7808 over 6 datasets |

