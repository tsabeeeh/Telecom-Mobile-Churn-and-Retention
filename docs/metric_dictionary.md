# Metric dictionary

| Metric | Definition | Formula | Caveat |
|---|---|---|---|
| Churn rate | Churned subscribers / subscribers in the segment | `SUM(is_churned)/COUNT(*)` | This dataset is a single snapshot: the rate is not time-based |
| Lift | Segment churn rate / overall churn rate | `rate / base_rate` | Lift of 1.0 means the segment churns exactly like the base |
| Annualised revenue at risk | Monthly charges of churned customers, x12 | `SUM(monthly_charges WHERE churned)*12` | A run-rate, not a realised loss: it assumes the churn repeats |
| Target segment | Month-to-month + fiber + electronic check + tenure <= 12 | see `vw_SaveOfferSizing` | A rule, chosen because it is reachable by a campaign, not because it is optimal |
| Save rate | Share of would-be churners retained by the offer | assumption, default 20% | **An assumption.** Nothing in this dataset measures offer response |
| Revenue protected | Churned revenue in the target x save rate | `churned_revenue * save_rate` | Move the save rate and the number moves; it is a sizing tool, not a forecast |
| Tenure band | 0-6, 7-12, 13-24, 25-48, 49+ months | see ETL | Zero-tenure customers sit in the first band by design |
