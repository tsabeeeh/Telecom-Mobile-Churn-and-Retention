# Mobile churn and retention

**Who churns, how much revenue leaves with them, and what a save offer is worth. Built on a subscriber
base generated from a documented operating model, with the data-quality work shown rather than skipped.**

Portfolio project on **synthetic data**: 24,000 subscribers generated from the process model in
`docs/process-model.md` by `generator/generate.py`, seed 20261225. No real subscriber, no client data,
and no published sample dataset behind it. Everything below is a finding about that model.

![Churn by contract](previews/fig1_churn_by_contract.png)

## The ask

> "Marketing wants to spend on a save offer. Before I sign it, I need to know who actually churns, what
> revenue leaves with them, which segment is worth targeting, and how sensitive the answer is to the
> save rate - because that number is an assumption, not a fact."

## Context and method

- **Grain.** One row per subscriber, 24,000 rows. `Churn` means the subscriber left inside the
  observation year; `tenure` is months served, which for a leaver is the months before they left. So
  every rate here is an annual rate over a live base, not a lifetime rate.
- **Currency.** Monthly charges in USD from the model's price list; no conversion applied.
- **Data quality first.** Seven checks run before the analysis (`docs/data_quality.md`): row count,
  unique ids, blank `TotalCharges` cast to NULL rather than zero, `Churn` values, negative charges,
  zero-tenure accounts kept and flagged, and a `TotalCharges` sanity check against tenure x charges.
- **Descriptive only.** No model, no churn score, no prediction. Every number is a rate, a lift or a
  revenue figure computed from the 24,000 rows.

## Findings

| Measure | Value |
|---|---|
| Subscribers | 24,000 |
| Churned | 4,138 (17.2%) |
| Average monthly charges | $73.51 |
| Annualised revenue at risk | $3,701,982 |
| Average tenure | 28.6 months |
| Customers with tech support | 41.2% |

**Churn rate by contract**

| Contract | Customers | Churn rate | Annualised revenue at risk |
|---|---|---|---|
| Month-to-month | 10,583 | 26.3% | $2,431,770 |
| One year | 7,541 | 13.4% | $927,414 |
| Two year | 5,876 | 5.9% | $342,798 |

**Churn rate by tenure band**

| Tenure | Customers | Churn rate |
|---|---|---|
| 0-6 months | 4,119 | 33.0% |
| 7-12 months | 2,910 | 19.3% |
| 13-24 months | 4,781 | 16.1% |
| 25-48 months | 7,171 | 14.7% |
| 49+ months | 5,019 | 8.0% |

**The combination that matters:** month-to-month on fibre churns at **31.5%** (5,147 customers, lift
1.83 against the 17.2% base). Two-year contracts on DSL or voice-only churn at 3.4% to 3.9%.

1. **Contract length is the strongest lever in the data.** 26.3% against 5.9% is a 4.4x spread, and it
   holds across payment method, tenure and access type.
2. **The first six months decide the customer.** 33.0% of new subscribers leave inside six months,
   against 8.0% after four years. Retention spend belongs in onboarding, not in the loyalty base.
3. **Fibre churns more, and it is not a price effect.** Fibre 20.4% against 14.3% on DSL and 13.4% on
   voice-only, while fibre customers pay more. In this model the driver is the fibre hazard multiplier,
   a stand-in for competition and service quality the data does not carry.
4. **Tech support is the retention product.** 13.0% churn with it, 20.2% without: the widest gap of any
   add-on, and the one with a clear monthly price against it.
5. **Manual payment is a churn marker.** Electronic check 21.0% against 14.8% to 16.0% for the other
   methods. It is a proxy for low engagement, and it is actionable.
6. **A save offer can be sized.** Month-to-month + fibre + electronic check + under 12 months is 718
   customers churning at 44.7%, carrying $26,495 a month of churned revenue. At a **20% save rate - an
   assumption, not a measurement** - that is $5,299 a month, or **$63,588 a year** protected. The report
   makes the save rate a parameter so a reader can test 10% and 30%.

## The decision this would drive

1. **Put the retention budget on the first six months.** 4,119 customers churning at 33.0%: onboarding,
   first-bill clarity and a 30-day check-in beat a blanket loyalty discount.
2. **Attack the month-to-month fibre cohort with a contract migration, not a discount.** 5,147 customers
   at 31.5%; a one-year upgrade changes the structural driver instead of buying one more month.
3. **Bundle tech support into the first 90 days.** 13.0% against 20.2% is the largest single effect
   after contract, and it is a product decision, not a campaign.
4. **Move electronic-check payers to direct debit** as a retention campaign in its own right: 7,459
   customers at 21.0%, and the fix is operational.
5. **Fund the save offer against the $63.6k-a-year sizing, and instrument the save rate** so the next
   iteration replaces the assumption with a measured number.

## Repo map

```
generator/             the seeded generator
docs/process-model.md  the operating model: segments, price list, churn hazards, observation window
data/raw/              subscriber-base.csv (generated) + data/README.md
sql/                   01_create_schema.sql, 02_load_staging.sql, 03_measures.sql (SQL Server 2022)
pipeline/              executed path: DuckDB load, data-quality gates, measures, charts
dax/measures.dax       Power BI measures, including the save-rate what-if
docs/                  data quality, metric dictionary, report specification
results/               query output (metrics.json + CSVs) - the source of every number
previews/              rendered dashboard images
```

## How to run

```bash
python3 generator/generate.py          # rebuild the base from the model (deterministic)
python3 pipeline/run_all.py            # load, run the data-quality checks, then the analysis
python3 pipeline/render_charts.py      # previews/*.png from results/metrics.json
```

SQL Server path: run `sql/01`, `sql/02`, `sql/03` in order (edit `@root` in `02`), then point Power BI
at `BI_Churn` and import `FactCustomerChurn` with the five dimensions.

**No SQL Server instance was available where this repo was built**: the T-SQL was written for SQL Server
2022 but not executed there. Everything reported as executed came from the DuckDB path.

## Limitations

- The population is a model. The directions are defensible and the parameters are written down, but they
  are assumptions, not measurements from an operator's base. Change a multiplier in
  `docs/process-model.md` and the numbers move.
- There is no usage, complaint, network-quality or price-change history in the base, so "fibre is a
  service problem" is an inference from the hazard structure, not a measured cause.
- The save rate is an assumption. The sizing is arithmetic on top of it, and the report says so wherever
  the number appears.
- Revenue figures describe this synthetic base, not a market.
