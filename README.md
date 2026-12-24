# Mobile churn and retention

**Who churns, how much revenue goes with them, and what a save offer is worth - built on the public
IBM Telco Customer Churn dataset, with the data-quality work shown rather than skipped.**

Portfolio project on a **public** dataset: IBM Telco Customer Churn, 7,043 subscribers, 21 fields,
committed as downloaded on 24 Dec 2026. No client or employer data is used.

![Churn by contract](previews/fig1_churn_by_contract.png)

## The ask

> "Marketing wants to spend on a save offer. Before I sign it, I need to know who actually churns,
> what revenue leaves with them, which segment is worth targeting, and how sensitive the answer is to
> the save rate - because that number is an assumption, not a fact."

## Context and method

- **Grain.** One row per subscriber, 7,043 rows. Churn is a flag, not a date, so every rate here is a
  snapshot rate rather than a time-based one - stated in the metric dictionary so nobody reads it as
  a monthly churn rate.
- **Currency.** The dataset is in USD; no conversion is applied.
- **Data quality first.** Seven checks run before the analysis (`docs/data_quality.md`): row count,
  unique ids, 11 blank `TotalCharges` cast to NULL rather than zero, `Churn` values, negative
  charges, the 11 zero-tenure customers kept and flagged, and a `TotalCharges` sanity check.
  `SeniorCitizen` is 0/1-coded in the source and mapped to a boolean in the ETL.
- **Descriptive only.** No model, no churn score, no prediction. Every number is a rate, a lift or a
  revenue figure computed from the 7,043 rows, because a portfolio piece should not claim a
  capability it does not demonstrate.

## Findings

| Measure | Value |
|---|---|
| Subscribers | 7,043 |
| Churned | 1,869 (26.5%) |
| Average monthly charges | $64.76 |
| Annualised revenue at risk | $1,669,570 |
| Average tenure | 32.4 months |
| Customers with tech support | 29.0% |

**Churn rate by contract**

| Contract | Customers | Churn rate |
|---|---|---|
| Month-to-month | 3,875 | 42.7% |
| One year | 1,473 | 11.3% |
| Two year | 1,695 | 2.8% |

**Churn rate by tenure band**

| Tenure | Customers | Churn rate |
|---|---|---|
| 0-6 months | 1,481 | 52.9% |
| 7-12 months | 705 | 35.9% |
| 13-24 months | 1,024 | 28.7% |
| 25-48 months | 1,594 | 20.4% |
| 49+ months | 2,239 | 9.5% |

**The combination that matters:** month-to-month on fiber optic churns at **54.6%** (2,128 customers,
lift 2.06 against the 26.5% base). Two-year contracts on DSL or on no internet churn at 0.8%-1.9%.

1. **Contract length is the strongest single lever in the data.** 42.7% against 2.8% is a 15x spread,
   and it survives every cut: payment method, tenure, internet service.
2. **The first six months decide the customer.** 52.9% of new subscribers churn inside six months;
   after four years the rate is 9.5%. Retention spend belongs in onboarding, not in the loyalty base.
3. **Fiber is a satisfaction problem, not a price problem.** Fiber churns at 41.9% against 19.0% on
   DSL, and fiber customers pay more - so this is not a cheap-customer effect.
4. **Manual payment is a churn marker.** Electronic check churns at 45.3% against 15.2%-16.7% for the
   two automatic methods. It is a proxy for low engagement, and it is actionable (migrate to direct
   debit).
5. **A save offer can be sized.** Month-to-month + fiber + electronic check + under 12 months is 631
   customers churning at 71.2%, carrying $37,166 a month of churned revenue. At a **20% save rate -
   an assumption, not a measurement** - that is $7,433 a month, or **$89,198 a year** protected. The
   report makes the save rate a parameter so the reader can test 10% and 30%.

## The decision this would drive

1. **Put the retention budget on the first six months, not on the whole base.** The 0-6 month cohort
   is 1,481 customers churning at 52.9%: onboarding, first-bill clarity and a 30-day check-in beat a
   blanket loyalty discount.
2. **Attack the month-to-month fiber cohort with a contract migration, not a discount.** 2,128
   customers at 54.6% churn; a one-year upgrade with a handset or data incentive changes the
   structural driver instead of buying one more month.
3. **Move electronic-check payers to direct debit** as a retention campaign in its own right: 2,365
   customers at 45.3% churn, and the fix is operational rather than commercial.
4. **Fund the save offer against the $89k-a-year sizing, and instrument the save rate** so the next
   iteration replaces the assumption with a measured number.

## Repo map

```
data/raw/            the public IBM extract, as downloaded + data/README.md
sql/                 01_create_schema.sql, 02_load_staging.sql, 03_measures.sql (SQL Server 2022)
pipeline/            executed path: DuckDB load, data-quality gates, measures, charts
dax/measures.dax     Power BI measures, including the save-rate what-if
docs/                data quality, metric dictionary, report specification
results/             query output (metrics.json + CSVs) - the source of every number
previews/            rendered dashboard images
```

## How to run

SQL Server path: run `sql/01`, `sql/02`, `sql/03` in order (edit `@root` in `02`), then point Power BI
at `BI_Churn` and import `FactCustomerChurn` with the five dimensions.

Reproduce every number and image without SQL Server:

```bash
python3 pipeline/run_all.py            # load, run the data-quality checks, then the analysis
python3 pipeline/render_charts.py      # previews/*.png from results/metrics.json
```

**No SQL Server instance was available where this repo was built**: the T-SQL was written for SQL
Server 2022 but not executed there. Everything reported as executed came from the DuckDB path.

## Limitations

- Churn is a snapshot flag, not an event with a date, so nothing here is a cohort or survival
  analysis. A real retention programme needs the churn date and the reason code.
- The save rate is an assumption. The sizing is arithmetic on top of it, and the report says so
  wherever the number appears.
- The dataset has no usage, no complaints, no network quality and no price-change history, so
  "fiber is a satisfaction problem" is an inference from the pattern, not a measured cause.
- This is a public sample dataset, not an operator's base; absolute revenue figures describe the
  sample.
