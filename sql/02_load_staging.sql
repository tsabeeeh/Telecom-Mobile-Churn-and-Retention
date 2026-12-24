USE BI_Churn;
GO
DECLARE @root NVARCHAR(400) = N'C:\portfolio\05-mobile-churn-retention\data\raw\';
DECLARE @sql NVARCHAR(MAX);
TRUNCATE TABLE stg.customer;
SET @sql = N'BULK INSERT stg.customer FROM ''' + @root + N'Telco-Customer-Churn.csv''
  WITH (FORMAT=''CSV'', FIRSTROW=2, FIELDTERMINATOR='','', ROWTERMINATOR=''0x0a'', TABLOCK,
        KEEPNULLS, DATAFILETYPE=''char'')';
EXEC sp_executesql @sql;
GO
INSERT INTO dbo.DimContract (contract_key, contract, contract_sort) VALUES
 (1,'Month-to-month',1),(2,'One year',2),(3,'Two year',3);
INSERT INTO dbo.DimInternet (internet_key, internet) VALUES (1,'DSL'),(2,'Fiber optic'),(3,'No');
INSERT INTO dbo.DimPayment (payment_key, payment, payment_type) VALUES
 (1,'Electronic check','Manual'),(2,'Mailed check','Manual'),
 (3,'Bank transfer (automatic)','Automatic'),(4,'Credit card (automatic)','Automatic');
INSERT INTO dbo.DimTenureBand (tenure_key, tenure_band, band_order) VALUES
 (1,'0-6 months',1),(2,'7-12 months',2),(3,'13-24 months',3),(4,'25-48 months',4),(5,'49+ months',5);
INSERT INTO dbo.DimCustomerSegment (segment_key, segment) VALUES
 (1,'Senior, no partner'),(2,'Senior, partner'),(3,'Family with dependents'),(4,'Single, no dependents');
GO
TRUNCATE TABLE dbo.FactCustomerChurn;
INSERT INTO dbo.FactCustomerChurn (customer_id, contract_key, internet_key, payment_key, tenure_key,
    segment_key, gender, is_senior, has_partner, has_dependents, tenure_months, monthly_charges,
    total_charges, is_churned, has_tech_support, has_online_security)
SELECT c.customerID, ct.contract_key, i.internet_key, p.payment_key,
       CASE WHEN c.tenure <= 6 THEN 1 WHEN c.tenure <= 12 THEN 2 WHEN c.tenure <= 24 THEN 3
            WHEN c.tenure <= 48 THEN 4 ELSE 5 END,
       CASE WHEN c.SeniorCitizen = 1 AND c.Partner = 'No' THEN 1
            WHEN c.SeniorCitizen = 1 THEN 2
            WHEN c.Dependents = 'Yes' THEN 3 ELSE 4 END,
       c.gender, c.SeniorCitizen, CASE WHEN c.Partner='Yes' THEN 1 ELSE 0 END,
       CASE WHEN c.Dependents='Yes' THEN 1 ELSE 0 END, c.tenure, c.MonthlyCharges,
       TRY_CAST(NULLIF(LTRIM(RTRIM(c.TotalCharges)),'') AS DECIMAL(12,2)),   -- 11 blanks -> NULL
       CASE WHEN c.Churn = 'Yes' THEN 1 ELSE 0 END,
       CASE WHEN c.TechSupport = 'Yes' THEN 1 ELSE 0 END,
       CASE WHEN c.OnlineSecurity = 'Yes' THEN 1 ELSE 0 END
FROM stg.customer c
JOIN dbo.DimContract ct ON ct.contract = c.Contract
JOIN dbo.DimInternet i ON i.internet = c.InternetService
JOIN dbo.DimPayment p ON p.payment = c.PaymentMethod;
GO
