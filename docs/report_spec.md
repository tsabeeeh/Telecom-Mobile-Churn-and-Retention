# Report specification - churn and retention

## Model
One fact, `FactCustomerChurn` (one row per subscriber), with dimensions for contract, internet
service, payment method, tenure band and customer segment. Descriptive analysis only: no score, no
model, no prediction - every number is a churn rate or a revenue figure computed directly from the
24,000 rows.

## Page 1 - Churn baseline
- Cards: customers, churn rate, annualised revenue at risk, average monthly charges, average tenure.
- Bar: churn rate by contract, with the base rate as a reference line and customer counts on the bars.
- Bar: churn rate by tenure band, ordered by tenure.
- Slicers: internet service, payment method, segment, senior citizen.

## Page 2 - Drivers
- Heatmap: contract x internet service, churn rate with customer counts.
- Bar: churn rate by payment method, split automatic vs manual.
- Bar: churn rate with and without tech support / online security (the two retention services in the
  dataset).

## Page 3 - Retention economics
- Funnel: target segment size -> churned customers -> revenue at risk -> revenue protected at a
  stated save rate.
- Table: top segments by annualised revenue at risk.
- A written assumption box for the save rate; the number is an assumption, not a measurement.

## Interaction notes
- Drill-through from any bar to the subscriber list for that segment.
- The save-rate parameter is a what-if parameter, so the reader can move it from 10% to 30% and see
  the protected revenue change.
