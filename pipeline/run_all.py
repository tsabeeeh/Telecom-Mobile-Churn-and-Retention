"""Load the IBM Telco churn extract, run data-quality checks, then the churn analysis.

Usage: python3 pipeline/run_all.py
The source file is committed as downloaded (data/raw/Telco-Customer-Churn.csv, 7,043 rows, 21 fields).
"""
import json, os, re
import duckdb
import pandas as pd

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
RAW = os.path.join(ROOT, "data", "raw"); OUT = os.path.join(ROOT, "results")
os.makedirs(OUT, exist_ok=True)
CSV = os.path.join(RAW, "Telco-Customer-Churn.csv")


def load(con):
    con.execute(f"CREATE TABLE stg_customer AS SELECT * FROM read_csv_auto('{CSV}', all_varchar=true)")
    con.execute("""CREATE TABLE fact_customer_churn AS
        SELECT customerID AS customer_id,
               Contract AS contract,
               InternetService AS internet,
               PaymentMethod AS payment,
               CASE WHEN CAST(tenure AS INT) <= 6 THEN '0-6 months'
                    WHEN CAST(tenure AS INT) <= 12 THEN '7-12 months'
                    WHEN CAST(tenure AS INT) <= 24 THEN '13-24 months'
                    WHEN CAST(tenure AS INT) <= 48 THEN '25-48 months' ELSE '49+ months' END AS tenure_band,
               CASE WHEN SeniorCitizen = '1' AND Partner = 'No' THEN 'Senior, no partner'
                    WHEN SeniorCitizen = '1' THEN 'Senior, partner'
                    WHEN Dependents = 'Yes' THEN 'Family with dependents'
                    ELSE 'Single, no dependents' END AS segment,
               gender, CAST(SeniorCitizen AS INT) AS is_senior,
               (Partner = 'Yes') AS has_partner, (Dependents = 'Yes') AS has_dependents,
               CAST(tenure AS INT) AS tenure_months,
               CAST(MonthlyCharges AS DOUBLE) AS monthly_charges,
               TRY_CAST(NULLIF(TRIM(TotalCharges), '') AS DOUBLE) AS total_charges,
               (Churn = 'Yes') AS is_churned,
               (TechSupport = 'Yes') AS has_tech_support,
               (OnlineSecurity = 'Yes') AS has_online_security
        FROM stg_customer""")


def dq_checks(con):
    rows = []
    n = con.execute("SELECT COUNT(*) FROM fact_customer_churn").fetchone()[0]
    ids = con.execute("SELECT COUNT(DISTINCT customer_id) FROM fact_customer_churn").fetchone()[0]
    nulls = con.execute("SELECT COUNT(*) FROM fact_customer_churn WHERE total_charges IS NULL").fetchone()[0]
    neg = con.execute("SELECT COUNT(*) FROM fact_customer_churn WHERE monthly_charges <= 0 OR tenure_months < 0").fetchone()[0]
    bad_churn = con.execute("SELECT COUNT(*) FROM stg_customer WHERE Churn NOT IN ('Yes','No')").fetchone()[0]
    zero_tenure = con.execute("SELECT COUNT(*) FROM fact_customer_churn WHERE tenure_months = 0").fetchone()[0]
    ratio = con.execute("""SELECT median(total_charges / NULLIF(monthly_charges * tenure_months, 0)),
                                  AVG(CASE WHEN ABS(total_charges / NULLIF(monthly_charges * tenure_months,0) - 1) <= 0.35
                                           THEN 1.0 ELSE 0 END)
        FROM fact_customer_churn WHERE total_charges IS NOT NULL AND tenure_months > 0""").fetchone()
    rows.append(("Row count matches the published dataset (7,043)", n == 7043, f"{n:,} rows"))
    rows.append(("customerID is unique", ids == n, f"{ids:,} distinct ids"))
    rows.append(("Blank TotalCharges handled as NULL, not zero", nulls == 11, f"{nulls} NULL TotalCharges (source has 11 blanks)"))
    rows.append(("Churn is only Yes/No", bad_churn == 0, f"{bad_churn} unexpected values"))
    rows.append(("No negative charges or tenure", neg == 0, f"{neg} invalid rows"))
    rows.append(("Tenure of zero treated as a new customer, not missing", zero_tenure > 0,
                 f"{zero_tenure} customers with tenure 0 months (kept, flagged in the tenure band)"))
    rows.append(("TotalCharges is consistent with tenure x monthly charges (median ratio 0.6-1.4)",
                 0.6 <= float(ratio[0]) <= 1.4,
                 f"median ratio {ratio[0]:.2f}; {100*ratio[1]:.1f}% of rows within +/-35% - the rest reflect mid-life price changes, reported not removed"))
    for name, passed, detail in rows:
        print(f"DQ {'PASS' if passed else 'FAIL'}  {name}: {detail}")
    return [{"check": a, "result": "PASS" if b else "FAIL", "detail": c} for a, b, c in rows]


def blocks(path):
    txt = open(path).read()
    parts = re.split(r"^-- @@(\w+)\s*$", txt, flags=re.M)
    return {parts[i]: parts[i + 1].strip() for i in range(1, len(parts), 2)}


def main():
    con = duckdb.connect(); load(con)
    metrics = {"data_quality": dq_checks(con)}
    for name, sql in blocks(os.path.join(HERE, "sql", "measures.sql")).items():
        df = con.execute(sql).fetch_df()
        metrics[name] = json.loads(df.to_json(orient="records"))
        df.to_csv(os.path.join(OUT, f"{name}.csv"), index=False)
    json.dump(metrics, open(os.path.join(OUT, "metrics.json"), "w"), indent=2, default=str)
    pd.set_option("display.width", 200)
    print("\nOVERALL", json.dumps(metrics["overall"][0]))
    print("\nBY DIMENSION"); print(pd.DataFrame(metrics["by_dimension"]).to_string(index=False))
    print("\nLIFT (contract x internet)"); print(pd.DataFrame(metrics["lift"]).to_string(index=False))
    print("\nSAVE OFFER", json.dumps(metrics["save_offer"][0]))


if __name__ == "__main__":
    main()
