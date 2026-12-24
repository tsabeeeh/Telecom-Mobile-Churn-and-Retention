-- @@overall
SELECT COUNT(*) AS customers, SUM(CAST(is_churned AS INT)) AS churned,
       ROUND(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*), 2) AS churn_rate_pct,
       ROUND(AVG(monthly_charges), 2) AS avg_monthly_charges,
       ROUND(SUM(CASE WHEN is_churned THEN monthly_charges ELSE 0 END) * 12, 0) AS annualised_revenue_at_risk,
       ROUND(AVG(tenure_months), 1) AS avg_tenure_months,
       ROUND(100.0 * SUM(CAST(has_tech_support AS INT)) / COUNT(*), 1) AS pct_with_tech_support
FROM fact_customer_churn;
-- @@by_dimension
SELECT 'Contract' AS dimension, contract AS member, COUNT(*) AS customers,
       SUM(CAST(is_churned AS INT)) AS churned,
       ROUND(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*), 2) AS churn_rate_pct,
       ROUND(SUM(monthly_charges), 2) AS monthly_revenue,
       ROUND(SUM(CASE WHEN is_churned THEN monthly_charges ELSE 0 END) * 12, 0) AS annualised_revenue_at_risk
FROM fact_customer_churn GROUP BY contract
UNION ALL
SELECT 'Internet', internet, COUNT(*), SUM(CAST(is_churned AS INT)),
       ROUND(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*), 2), ROUND(SUM(monthly_charges), 2),
       ROUND(SUM(CASE WHEN is_churned THEN monthly_charges ELSE 0 END) * 12, 0)
FROM fact_customer_churn GROUP BY internet
UNION ALL
SELECT 'Payment', payment, COUNT(*), SUM(CAST(is_churned AS INT)),
       ROUND(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*), 2), ROUND(SUM(monthly_charges), 2),
       ROUND(SUM(CASE WHEN is_churned THEN monthly_charges ELSE 0 END) * 12, 0)
FROM fact_customer_churn GROUP BY payment
UNION ALL
SELECT 'Tenure band', tenure_band, COUNT(*), SUM(CAST(is_churned AS INT)),
       ROUND(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*), 2), ROUND(SUM(monthly_charges), 2),
       ROUND(SUM(CASE WHEN is_churned THEN monthly_charges ELSE 0 END) * 12, 0)
FROM fact_customer_churn GROUP BY tenure_band
UNION ALL
SELECT 'Segment', segment, COUNT(*), SUM(CAST(is_churned AS INT)),
       ROUND(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*), 2), ROUND(SUM(monthly_charges), 2),
       ROUND(SUM(CASE WHEN is_churned THEN monthly_charges ELSE 0 END) * 12, 0)
FROM fact_customer_churn GROUP BY segment;
-- @@lift
WITH base AS (SELECT 1.0 * SUM(CAST(is_churned AS INT)) / COUNT(*) AS base_rate FROM fact_customer_churn)
SELECT contract, internet, COUNT(*) AS customers,
       ROUND(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*), 2) AS churn_rate_pct,
       ROUND((1.0 * SUM(CAST(is_churned AS INT)) / COUNT(*)) / (SELECT base_rate FROM base), 2) AS lift,
       ROUND(SUM(monthly_charges), 2) AS monthly_revenue
FROM fact_customer_churn GROUP BY contract, internet ORDER BY churn_rate_pct DESC;
-- @@save_offer
WITH target AS (
  SELECT * FROM fact_customer_churn
  WHERE contract = 'Month-to-month' AND internet = 'Fiber optic'
    AND payment = 'Electronic check' AND tenure_months <= 12)
SELECT COUNT(*) AS target_customers, SUM(CAST(is_churned AS INT)) AS churned_in_target,
       ROUND(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*), 2) AS churn_rate_pct,
       ROUND(SUM(monthly_charges), 2) AS monthly_revenue,
       ROUND(SUM(CASE WHEN is_churned THEN monthly_charges ELSE 0 END), 2) AS monthly_revenue_churned,
       ROUND(0.20 * SUM(CASE WHEN is_churned THEN monthly_charges ELSE 0 END), 2) AS monthly_revenue_protected_at_20pct,
       ROUND(12 * 0.20 * SUM(CASE WHEN is_churned THEN monthly_charges ELSE 0 END), 0) AS annual_revenue_protected_at_20pct
FROM target;
-- @@services
SELECT
  CASE WHEN has_tech_support THEN 'Tech support' ELSE 'No tech support' END AS tech_support,
  ROUND(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*), 2) AS churn_rate_pct,
  COUNT(*) AS customers
FROM fact_customer_churn GROUP BY 1
UNION ALL
SELECT CASE WHEN has_online_security THEN 'Online security' ELSE 'No online security' END,
       ROUND(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*), 2), COUNT(*)
FROM fact_customer_churn GROUP BY 1;
