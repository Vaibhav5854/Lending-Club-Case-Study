-- =====================================================================
-- Lending Club Loan Default Analysis
-- Script 3 of 3: views that Power BI reads from MySQL
-- Import these in Power BI: Get data > MySQL database > lending_club
-- =====================================================================
USE lending_club;

-- Fact view: one row per loan, with readable labels
CREATE OR REPLACE VIEW vw_loans AS
SELECT id, issue_d, issue_year, issue_month,
       loan_amnt, funded_amnt, term, CONCAT(term, ' months') AS term_label,
       int_rate, installment, grade, sub_grade, emp_length, home_ownership,
       annual_inc, verification_status, purpose, addr_state, dti,
       inq_last_6mths, revol_util, pub_rec_bankruptcies,
       loan_status, is_default, loss_amount, interest_earned,
       interest_earned - loss_amount AS net_contribution,
       red_flags,
       CASE WHEN red_flags >= 3 THEN '3+' ELSE CAST(red_flags AS CHAR) END AS red_flag_group,
       loan_amnt_band, income_band, int_rate_band, dti_band, emp_length_band
FROM loans;

-- Grade summary
CREATE OR REPLACE VIEW vw_grade_summary AS
SELECT grade,
       COUNT(*)                         AS loans,
       SUM(is_default)                  AS defaults,
       ROUND(AVG(is_default), 4)        AS default_rate,
       ROUND(AVG(int_rate), 2)          AS avg_int_rate,
       SUM(funded_amnt)                 AS funded,
       SUM(loss_amount)                 AS principal_lost
FROM loans
GROUP BY grade;

-- Purpose summary, including net return per $100 lent
CREATE OR REPLACE VIEW vw_purpose_summary AS
SELECT purpose,
       COUNT(*)                                       AS loans,
       ROUND(AVG(is_default), 4)                      AS default_rate,
       SUM(funded_amnt)                               AS funded,
       SUM(interest_earned)                           AS interest_earned,
       SUM(loss_amount)                               AS principal_lost,
       ROUND(100 * (SUM(interest_earned) - SUM(loss_amount)) / SUM(funded_amnt), 2) AS net_per_100_lent
FROM loans
GROUP BY purpose;

-- Business impact of a rejection rule at each red-flag threshold
CREATE OR REPLACE VIEW vw_redflag_impact AS
WITH thresholds AS (
    SELECT 1 AS k UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
)
SELECT t.k                         AS reject_if_flags_at_least,
       COUNT(*)                    AS loans_rejected,
       SUM(l.is_default)           AS defaults_caught,
       SUM(1 - l.is_default)       AS good_loans_lost,
       SUM(l.loss_amount)          AS loss_avoided,
       SUM(l.interest_earned)      AS interest_given_up,
       SUM(l.loss_amount) - SUM(l.interest_earned) AS net_impact
FROM thresholds t
JOIN loans l ON l.red_flags >= t.k
GROUP BY t.k;

-- Quick check
SELECT * FROM vw_redflag_impact ORDER BY reject_if_flags_at_least;
