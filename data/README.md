# Data

`raw/Telco-Customer-Churn.csv` is the public **IBM Telco Customer Churn** sample dataset, committed as
downloaded on **24 Dec 2026** from
`https://raw.githubusercontent.com/IBM/telco-customer-churn-on-icp4d/master/data/Telco-Customer-Churn.csv`.

- 7,043 rows, 21 fields, one row per subscriber (fictional telecom from the IBM sample).
- Charges are in **USD**, monthly, as published. No currency conversion is applied.
- 11 rows have a blank `TotalCharges`; the ETL casts them to NULL and the data-quality section counts
  them rather than silently dropping or zero-filling them.
- No client, employer or operator data is used in this project.
