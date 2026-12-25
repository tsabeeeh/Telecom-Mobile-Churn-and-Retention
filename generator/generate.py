"""Generate a synthetic subscriber base for the churn analysis.

The base is built from the process model in docs/process-model.md, not sampled from
any published dataset. One row per subscriber, in the column set the pipeline expects.
Deterministic: the same seed produces the same file.

    python3 generator/generate.py            # writes data/raw/subscriber-base.csv
"""
import csv, math, os, random

SEED = 20261225
N = 24000
MONTHS = 72                     # months of acquisition history
rng = random.Random(SEED)
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "data", "raw", "subscriber-base.csv")

ADDONS = [("OnlineSecurity", 6.0, 0.55), ("OnlineBackup", 5.0, 0.45), ("DeviceProtection", 5.0, 0.40),
          ("TechSupport", 8.0, 0.35), ("StreamingTV", 11.0, 0.38), ("StreamingMovies", 11.0, 0.32)]

def pick(seq, weights):
    return rng.choices(seq, weights=weights, k=1)[0]

def make_subscriber(i):
    """One subscriber, or None when they left before the observation year."""
    segment = pick(["Consumer", "SMB", "SoHo"], [70, 20, 10])
    smb = segment != "Consumer"
    contract = pick(["Month-to-month", "One year", "Two year"],
                    [60, 25, 15] if not smb else [40, 35, 25])
    internet = pick(["Fiber optic", "DSL", "No"], [55, 30, 15])
    acq_month = rng.randrange(MONTHS)                      # 0 = oldest cohort
    age_months = MONTHS - acq_month                        # exposure so far

    base = {"Fiber optic": 55.0, "DSL": 35.0, "No": 20.0}[internet] * (1.30 if smb else 1.0)
    phone = rng.random() < (0.85 if not smb else 0.95)
    lines = 0
    if phone:
        lines = pick([1, 2, 3], [70, 22, 8]) if not smb else pick([2, 3, 5], [40, 35, 25])
    charges = base + (6.0 if phone else 0.0) + 3.0 * max(0, lines - 1)

    addon_flags = {}
    support = False
    for name, price, takeup in ADDONS:
        p = takeup * (1.25 if smb else 1.0)
        if internet == "No" and name.startswith("Streaming"):
            p *= 0.5
        has = rng.random() < p
        addon_flags[name] = has
        if has:
            charges += price
            if name == "TechSupport":
                support = True
    paperless = rng.random() < (0.62 if not smb else 0.55)
    payment = pick(["Electronic check", "Mailed check", "Bank transfer (automatic)", "Credit card (automatic)"],
                   [34, 16, 26, 24])
    senior = (not smb) and rng.random() < 0.16
    partner = rng.random() < (0.48 if not smb else 0.75)
    dependents = (not smb) and rng.random() < (0.30 if partner else 0.12)

    # monthly churn hazard from the model
    h0 = {"Month-to-month": 0.0225, "One year": 0.0100, "Two year": 0.0045}[contract]
    h0 *= {"Consumer": 1.0, "SMB": 0.85, "SoHo": 1.15}[segment]
    if internet == "Fiber optic": h0 *= 1.45
    if support: h0 *= 0.60
    if payment == "Electronic check": h0 *= 1.45
    if paperless: h0 *= 1.06
    h0 *= 1.0 + max(0.0, charges - 60.0) / 240.0
    if dependents: h0 *= 0.85
    if partner: h0 *= 0.92

    exit_month = None
    for m in range(1, age_months + 1):
        hazard = h0
        if m <= 3: hazard *= 2.2
        elif m <= 6: hazard *= 1.5
        elif m <= 12: hazard *= 1.15
        elif m > 48: hazard *= 0.72
        hazard *= 1.0 + 0.10 * math.sin((m % 12) / 12 * 2 * math.pi)
        if rng.random() < hazard:
            exit_month = m
            break

    if exit_month is not None:
        left_at = acq_month + exit_month
        if left_at <= MONTHS - 12:
            return None
        churned = True
        tenure = exit_month
    else:
        churned = False
        tenure = age_months

    total = round(charges * tenure, 2)
    blank_total = (tenure == 0)                      # brand-new accounts carry no billed total yet
    row = {
        "customerID": f"SUB-{i:06d}",
        "gender": "Female" if rng.random() < 0.5 else "Male",
        "SeniorCitizen": 1 if senior else 0,
        "Partner": "Yes" if partner else "No",
        "Dependents": "Yes" if dependents else "No",
        "tenure": tenure,
        "PhoneService": "Yes" if phone else "No",
        "MultipleLines": ("No phone service" if not phone else ("Yes" if lines > 1 else "No")),
        "InternetService": internet,
        "OnlineSecurity": "Yes" if addon_flags["OnlineSecurity"] else ("No internet service" if internet == "No" else "No"),
        "OnlineBackup": "Yes" if addon_flags["OnlineBackup"] else ("No internet service" if internet == "No" else "No"),
        "DeviceProtection": "Yes" if addon_flags["DeviceProtection"] else ("No internet service" if internet == "No" else "No"),
        "TechSupport": "Yes" if addon_flags["TechSupport"] else ("No internet service" if internet == "No" else "No"),
        "StreamingTV": "Yes" if addon_flags["StreamingTV"] else ("No internet service" if internet == "No" else "No"),
        "StreamingMovies": "Yes" if addon_flags["StreamingMovies"] else ("No internet service" if internet == "No" else "No"),
        "Contract": contract,
        "PaperlessBilling": "Yes" if paperless else "No",
        "PaymentMethod": payment,
        "MonthlyCharges": round(charges, 2),
        "TotalCharges": "" if blank_total else f"{total:.2f}",
        "Churn": "Yes" if churned else "No",
        "segment": segment,
        "acquisition_month": acq_month,
    }
    return row

FIELDS = ["customerID", "gender", "SeniorCitizen", "Partner", "Dependents", "tenure", "PhoneService",
          "MultipleLines", "InternetService", "OnlineSecurity", "OnlineBackup", "DeviceProtection",
          "TechSupport", "StreamingTV", "StreamingMovies", "Contract", "PaperlessBilling",
          "PaymentMethod", "MonthlyCharges", "TotalCharges", "Churn", "segment", "acquisition_month"]

if __name__ == "__main__":
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    rows, i = [], 0
    while len(rows) < N:
        i += 1
        r = make_subscriber(i)
        if r is not None:
            rows.append(r)
    with open(OUT, "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=FIELDS); w.writeheader(); w.writerows(rows)
    churn = sum(1 for r in rows if r["Churn"] == "Yes")
    print(f"rows={len(rows)} churned={churn} rate={churn/len(rows)*100:.2f}% blank_total={sum(1 for r in rows if r['TotalCharges']=='')}")
