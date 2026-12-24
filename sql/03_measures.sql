/* Churn analysis views. Descriptive and segment-based: no model, no score, no prediction. */
USE BI_Churn;
GO
CREATE OR ALTER VIEW dbo.vw_ChurnOverall AS
SELECT COUNT(*) AS customers,
       SUM(CAST(is_churned AS INT)) AS churned,
       CAST(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*) AS DECIMAL(6,2)) AS churn_rate_pct,
       CAST(AVG(monthly_charges) AS DECIMAL(10,2)) AS avg_monthly_charges,
       CAST(SUM(CASE WHEN is_churned = 1 THEN monthly_charges ELSE 0 END) * 12 AS DECIMAL(14,2)) AS annualised_revenue_at_risk
FROM dbo.FactCustomerChurn;
GO
CREATE OR ALTER VIEW dbo.vw_ChurnByDimension AS
SELECT 'Contract' AS dimension, c.contract AS member, COUNT(*) AS customers,
       SUM(CAST(f.is_churned AS INT)) AS churned,
       CAST(100.0 * SUM(CAST(f.is_churned AS INT)) / COUNT(*) AS DECIMAL(6,2)) AS churn_rate_pct,
       CAST(SUM(f.monthly_charges) AS DECIMAL(12,2)) AS monthly_revenue
FROM dbo.FactCustomerChurn f JOIN dbo.DimContract c ON c.contract_key = f.contract_key GROUP BY c.contract
UNION ALL
SELECT 'Internet', i.internet, COUNT(*), SUM(CAST(f.is_churned AS INT)),
       CAST(100.0 * SUM(CAST(f.is_churned AS INT)) / COUNT(*) AS DECIMAL(6,2)),
       CAST(SUM(f.monthly_charges) AS DECIMAL(12,2))
FROM dbo.FactCustomerChurn f JOIN dbo.DimInternet i ON i.internet_key = f.internet_key GROUP BY i.internet
UNION ALL
SELECT 'Payment', p.payment, COUNT(*), SUM(CAST(f.is_churned AS INT)),
       CAST(100.0 * SUM(CAST(f.is_churned AS INT)) / COUNT(*) AS DECIMAL(6,2)),
       CAST(SUM(f.monthly_charges) AS DECIMAL(12,2))
FROM dbo.FactCustomerChurn f JOIN dbo.DimPayment p ON p.payment_key = f.payment_key GROUP BY p.payment
UNION ALL
SELECT 'Tenure band', t.tenure_band, COUNT(*), SUM(CAST(f.is_churned AS INT)),
       CAST(100.0 * SUM(CAST(f.is_churned AS INT)) / COUNT(*) AS DECIMAL(6,2)),
       CAST(SUM(f.monthly_charges) AS DECIMAL(12,2))
FROM dbo.FactCustomerChurn f JOIN dbo.DimTenureBand t ON t.tenure_key = f.tenure_key GROUP BY t.tenure_band;
GO
/* Lift: how much worse a segment churns than the base rate. */
CREATE OR ALTER VIEW dbo.vw_ChurnLift AS
WITH base AS (SELECT 1.0 * SUM(CAST(is_churned AS INT)) / COUNT(*) AS base_rate FROM dbo.FactCustomerChurn)
SELECT c.contract, i.internet, COUNT(*) AS customers,
       CAST(100.0 * SUM(CAST(f.is_churned AS INT)) / COUNT(*) AS DECIMAL(6,2)) AS churn_rate_pct,
       CAST((1.0 * SUM(CAST(f.is_churned AS INT)) / COUNT(*)) / (SELECT base_rate FROM base) AS DECIMAL(6,2)) AS lift,
       CAST(SUM(f.monthly_charges) AS DECIMAL(12,2)) AS monthly_revenue
FROM dbo.FactCustomerChurn f
JOIN dbo.DimContract c ON c.contract_key = f.contract_key
JOIN dbo.DimInternet i ON i.internet_key = f.internet_key
GROUP BY c.contract, i.internet;
GO
/* Save-offer sizing: the highest-risk reachable segment, with an explicit save-rate assumption. */
CREATE OR ALTER VIEW dbo.vw_SaveOfferSizing AS
WITH target AS (
    SELECT f.* FROM dbo.FactCustomerChurn f
    JOIN dbo.DimContract c ON c.contract_key = f.contract_key
    JOIN dbo.DimInternet i ON i.internet_key = f.internet_key
    JOIN dbo.DimPayment p ON p.payment_key = f.payment_key
    WHERE c.contract = 'Month-to-month' AND i.internet = 'Fiber optic'
      AND p.payment = 'Electronic check' AND f.tenure_months <= 12
)
SELECT COUNT(*) AS target_customers,
       SUM(CAST(is_churned AS INT)) AS churned_in_target,
       CAST(100.0 * SUM(CAST(is_churned AS INT)) / COUNT(*) AS DECIMAL(6,2)) AS churn_rate_pct,
       CAST(SUM(monthly_charges) AS DECIMAL(12,2)) AS monthly_revenue,
       CAST(SUM(CASE WHEN is_churned = 1 THEN monthly_charges ELSE 0 END) AS DECIMAL(12,2)) AS monthly_revenue_churned,
       CAST(0.20 * SUM(CASE WHEN is_churned = 1 THEN monthly_charges ELSE 0 END) AS DECIMAL(12,2)) AS monthly_revenue_protected_at_20pct,
       CAST(12 * 0.20 * SUM(CASE WHEN is_churned = 1 THEN monthly_charges ELSE 0 END) AS DECIMAL(14,2)) AS annual_revenue_protected_at_20pct
FROM target;
GO
