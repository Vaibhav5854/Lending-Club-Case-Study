-- =====================================================================
-- Lending Club Loan Default Analysis
-- Script 1 of 3: create the database and load the cleaned data
-- Run in MySQL Workbench (MySQL 8.0+)
-- Input: loans_clean.csv, exported by Lending_Club_Analysis.ipynb
-- =====================================================================

DROP DATABASE IF EXISTS lending_club;
CREATE DATABASE lending_club;
USE lending_club;

-- One row per completed loan (Fully Paid or Charged Off), 2007-2011
CREATE TABLE loans (
    id                    INT            NOT NULL,
    issue_d               DATE           NOT NULL,
    issue_year            SMALLINT       NOT NULL,
    issue_month           TINYINT        NOT NULL,
    loan_amnt             DECIMAL(10,2)  NOT NULL,
    funded_amnt           DECIMAL(10,2)  NOT NULL,
    term                  TINYINT        NOT NULL,   -- months: 36 or 60
    int_rate              DECIMAL(5,2)   NOT NULL,   -- percent, e.g. 10.65
    installment           DECIMAL(10,2)  NOT NULL,
    grade                 CHAR(1)        NOT NULL,
    sub_grade             CHAR(2)        NOT NULL,
    emp_length            TINYINT        NOT NULL,   -- years, 0 = under 1, 10 = 10+
    home_ownership        VARCHAR(10)    NOT NULL,
    annual_inc            DECIMAL(12,2)  NOT NULL,
    verification_status   VARCHAR(20)    NOT NULL,
    purpose               VARCHAR(30)    NOT NULL,
    addr_state            CHAR(2)        NOT NULL,
    dti                   DECIMAL(5,2)   NOT NULL,
    inq_last_6mths        TINYINT        NOT NULL,
    revol_util            DECIMAL(5,2)   NOT NULL,
    pub_rec_bankruptcies  TINYINT        NOT NULL,
    loan_status           VARCHAR(15)    NOT NULL,
    is_default            TINYINT        NOT NULL,   -- 1 = Charged Off
    loss_amount           DECIMAL(12,2)  NOT NULL,   -- principal never recovered
    interest_earned       DECIMAL(12,2)  NOT NULL,   -- interest actually received
    red_flags             TINYINT        NOT NULL,   -- 0-5 warning signs at application
    loan_amnt_band        VARCHAR(10)    NOT NULL,
    income_band           VARCHAR(10)    NOT NULL,
    int_rate_band         VARCHAR(10)    NOT NULL,
    dti_band              VARCHAR(10)    NOT NULL,
    emp_length_band       VARCHAR(10)    NOT NULL,
    PRIMARY KEY (id),
    INDEX idx_grade (grade),
    INDEX idx_purpose (purpose),
    INDEX idx_state (addr_state),
    INDEX idx_year (issue_year)
);

-- ---------------------------------------------------------------------
-- Load the CSV (fast way). Change the path to where your file is.
-- Use forward slashes on Windows.
-- If you get "Loading local data is disabled", see the README in this
-- folder (two settings to switch on), or use the Table Data Import
-- Wizard instead: right-click the loans table > Table Data Import Wizard.
-- ---------------------------------------------------------------------
LOAD DATA LOCAL INFILE 'C:/lending club/loans_clean.csv'
INTO TABLE loans
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- Check the load: expect 36,439 rows, 5,229 defaults
SELECT COUNT(*) AS rows_loaded, SUM(is_default) AS defaults FROM loans;
