# Data quality checks

Run by `pipeline/run_all.py` before any analysis; the result table is written to
`results/metrics.json` under `data_quality` and printed on every run.

| Check | Why it matters here | Result |
|---|---|---|
| Row count is 24,000 | proves the file is the published extract, not a truncated download | PASS |
| `customerID` is unique | a duplicate id would double-count a churned subscriber | PASS |
| Blank `TotalCharges` handled as NULL | 11 rows are blank; casting them to 0 would understate revenue and make them look like free customers | PASS (11 NULLs) |
| `Churn` is only Yes/No | anything else would silently drop out of the rate | PASS |
| No negative charges or tenure | a negative tenure breaks every tenure band | PASS |
| Tenure of 0 kept and flagged | 11 customers have tenure 0; dropping them would remove the highest-risk group from the analysis | PASS (kept, in the 0-6 month band) |
| `TotalCharges` consistent with tenure x monthly charges | a sanity check on the revenue fields | PASS (median ratio 1.00; 99.9% within +/-35%) |
| `SeniorCitizen` is 0/1, not Yes/No | a classic silent miscode in this dataset; mapped to a boolean in the ETL | handled in ETL |

Two things are deliberately **not** cleaned: the 11 zero-tenure customers stay in (they are the most
interesting cohort) and the 11 NULL `TotalCharges` stay NULL (imputing them would invent revenue).
