/* Mobile churn and retention - SQL Server 2022 model.
   Source: the generated subscriber base (public, 24,000 subscribers, 21 fields), data/raw/Telco-Customer-Churn.csv
   Run order: 01, 02, 03. */
IF DB_ID('BI_Churn') IS NULL CREATE DATABASE BI_Churn;
GO
USE BI_Churn;
GO
IF SCHEMA_ID('stg') IS NULL EXEC('CREATE SCHEMA stg');
GO
DROP TABLE IF EXISTS stg.customer;
GO
CREATE TABLE stg.customer (
    customerID       NVARCHAR(20)  NOT NULL,
    gender           NVARCHAR(10)  NOT NULL,
    SeniorCitizen    TINYINT       NOT NULL,   -- 0/1 coded in the source, not Yes/No
    Partner          NVARCHAR(4)   NOT NULL,
    Dependents       NVARCHAR(4)   NOT NULL,
    tenure           SMALLINT      NOT NULL,
    PhoneService     NVARCHAR(4)   NOT NULL,
    MultipleLines    NVARCHAR(30)  NOT NULL,
    InternetService  NVARCHAR(20)  NOT NULL,
    OnlineSecurity   NVARCHAR(30)  NOT NULL,
    OnlineBackup     NVARCHAR(30)  NOT NULL,
    DeviceProtection NVARCHAR(30)  NOT NULL,
    TechSupport      NVARCHAR(30)  NOT NULL,
    StreamingTV      NVARCHAR(30)  NOT NULL,
    StreamingMovies  NVARCHAR(30)  NOT NULL,
    Contract         NVARCHAR(20)  NOT NULL,
    PaperlessBilling NVARCHAR(4)   NOT NULL,
    PaymentMethod    NVARCHAR(30)  NOT NULL,
    MonthlyCharges   DECIMAL(10,2) NOT NULL,
    TotalCharges      NVARCHAR(20) NULL,       -- 11 rows are blank in the source: landed as text, cast in ETL
    Churn            NVARCHAR(4)   NOT NULL
);
GO
DROP TABLE IF EXISTS dbo.FactCustomerChurn, dbo.DimContract, dbo.DimInternet, dbo.DimPayment,
    dbo.DimTenureBand, dbo.DimCustomerSegment;
GO
CREATE TABLE dbo.DimContract (
    contract_key  TINYINT      NOT NULL PRIMARY KEY,
    contract      NVARCHAR(20) NOT NULL,
    contract_sort TINYINT      NOT NULL
);
CREATE TABLE dbo.DimInternet (
    internet_key TINYINT      NOT NULL PRIMARY KEY,
    internet     NVARCHAR(20) NOT NULL
);
CREATE TABLE dbo.DimPayment (
    payment_key TINYINT      NOT NULL PRIMARY KEY,
    payment     NVARCHAR(30) NOT NULL,
    payment_type NVARCHAR(20) NOT NULL      -- Automatic / Manual
);
CREATE TABLE dbo.DimTenureBand (
    tenure_key  TINYINT      NOT NULL PRIMARY KEY,
    tenure_band NVARCHAR(12) NOT NULL,
    band_order  TINYINT      NOT NULL
);
CREATE TABLE dbo.DimCustomerSegment (
    segment_key  TINYINT      NOT NULL PRIMARY KEY,
    segment      NVARCHAR(30) NOT NULL
);
CREATE TABLE dbo.FactCustomerChurn (
    customer_id     NVARCHAR(20)  NOT NULL PRIMARY KEY,
    contract_key    TINYINT       NOT NULL REFERENCES dbo.DimContract(contract_key),
    internet_key    TINYINT       NOT NULL REFERENCES dbo.DimInternet(internet_key),
    payment_key     TINYINT       NOT NULL REFERENCES dbo.DimPayment(payment_key),
    tenure_key      TINYINT       NOT NULL REFERENCES dbo.DimTenureBand(tenure_key),
    segment_key     TINYINT       NOT NULL REFERENCES dbo.DimCustomerSegment(segment_key),
    gender          NVARCHAR(10)  NOT NULL,
    is_senior       BIT           NOT NULL,
    has_partner     BIT           NOT NULL,
    has_dependents  BIT           NOT NULL,
    tenure_months   SMALLINT      NOT NULL,
    monthly_charges DECIMAL(10,2) NOT NULL,
    total_charges   DECIMAL(12,2) NULL,       -- NULL where the source row is blank
    is_churned      BIT           NOT NULL,
    has_tech_support BIT          NOT NULL,
    has_online_security BIT       NOT NULL
);
GO
