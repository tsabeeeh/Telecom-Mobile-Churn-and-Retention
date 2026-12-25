# The process model behind the subscriber base

The base in `data/raw/subscriber-base.csv` is generated, not sampled from any published dataset. It comes
from the model below, written before the generator, so the analysis has a stated population behind it
instead of a file of unexplained rows.

## Who is in the base

A prepaid-and-contract mobile operator selling to three segments:

| Segment | Share of acquisitions | Notes |
|---|---|---|
| Consumer | 70% | single lines, price sensitive |
| SMB | 20% | multi-line, higher ARPU, stickier |
| SoHo | 10% | one or two lines, high churn, low support usage |

## What a subscriber buys

- **Contract**: month-to-month, one year, two year. Consumers are mostly month-to-month (60/25/15);
  business buyers take longer terms (40/35/25).
- **Access**: fibre, DSL, or voice only (55/30/15).
- **Price**: a base access charge (fibre 55, DSL 35, voice 20, business multiplier 1.30), a phone line
  at 6, 3 for each additional line, and six add-ons: security 6, backup 5, device protection 5, tech
  support 8, streaming TV 11, streaming movies 11.
- **Payment method**: electronic check, mailed check, bank transfer, credit card (34/16/26/24).
- **Paperless billing**: 62% of consumers, 55% of business.

## How a subscriber leaves

Churn is a monthly hazard, not a single draw. The base hazard by contract is 2.25% a month on
month-to-month, 1.00% on one year and 0.45% on two year. It is then multiplied by:

| Factor | Multiplier | Why it is in the model |
|---|---|---|
| Segment | SMB 0.85, SoHo 1.15 | business accounts are stickier, one-person businesses are not |
| Fibre access | 1.45 | faster product, more competition, more to complain about |
| Tech support add-on | 0.60 | support is the retention product |
| Electronic check | 1.45 | manual payment is a low-engagement marker |
| Paperless billing | 1.06 | mild engagement effect |
| Price | 1 + max(0, charges - 60) / 240 | each dollar above 60 adds a quarter of a percent |
| Dependents, partner | 0.85, 0.92 | household stability |

Tenure enters as a lifecycle curve: the hazard is multiplied by 2.2 in months 1 to 3, 1.5 in months 4
to 6, 1.15 in months 7 to 12, and by 0.72 after month 48. A seasonal factor of ±10% is applied across
the year.

## The observation window

Subscribers are acquired across 72 months. The snapshot is taken at the end of the observation year, and
holds two kinds of subscriber:

- **active** subscribers, whose tenure is their months of service to date, and
- **leavers** who left inside the observation year, whose tenure is the months they served before they
  left.

Anyone who left before the observation year is not in the base. That is what makes the churn rate an
annual rate over a live base rather than a lifetime rate over everyone who ever signed up.

## What this model is, and is not

It is a defensible operating picture: the effects are the ones a retention team argues about, the
directions come from how mobile markets behave, and every number is stated above so a reader can
disagree with a parameter and re-run it.

It is not a fitted model of any operator. There is no real subscriber in this file, no real price list
and no real churn event. Anything here that looks like a finding is a finding about this model, and the
analysis in `README.md` is written that way.

Reproduce the file exactly:

```bash
python3 generator/generate.py     # seed 20261225, 24,000 subscribers
```
