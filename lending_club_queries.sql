-- Lending Club Loan Default Analysis: SQL queries
-- Table: loans (one row per completed loan, built from loans_clean.csv)
-- Written for SQLite; works in MySQL / PostgreSQL / SQL Server with minor changes

-- Q1. Portfolio KPIs: how big is the book and how much did defaults cost?
SELECT COUNT(*)                                  AS total_loans,
       ROUND(SUM(funded_amnt) / 1e6, 1)          AS funded_musd,
       SUM(is_default)                           AS defaulted_loans,
       ROUND(100.0 * AVG(is_default), 2)         AS default_rate_pct,
       ROUND(SUM(loss_amount) / 1e6, 1)          AS principal_lost_musd,
       ROUND(100.0 * SUM(loss_amount) / SUM(funded_amnt), 2) AS loss_rate_pct
FROM loans;

-- Q2. Default rate and money lost by grade
SELECT grade,
       COUNT(*)                            AS loans,
       ROUND(AVG(int_rate), 2)             AS avg_int_rate,
       ROUND(100.0 * AVG(is_default), 2)   AS default_rate_pct,
       ROUND(SUM(loss_amount) / 1e6, 2)    AS loss_musd
FROM loans
GROUP BY grade
ORDER BY grade;

-- Q3. Which loan purposes are riskiest? (ranked with a window function)
SELECT purpose,
       COUNT(*)                                          AS loans,
       ROUND(100.0 * AVG(is_default), 2)                 AS default_rate_pct,
       RANK() OVER (ORDER BY AVG(is_default) DESC)       AS risk_rank
FROM loans
GROUP BY purpose
ORDER BY risk_rank;

-- Q4. Risk by term and income band (CASE WHEN bucketing in SQL)
SELECT term,
       CASE WHEN annual_inc < 40000  THEN '1. <40k'
            WHEN annual_inc < 80000  THEN '2. 40-80k'
            ELSE                          '3. 80k+' END  AS income_band,
       COUNT(*)                                        AS loans,
       ROUND(100.0 * AVG(is_default), 2)               AS default_rate_pct
FROM loans
GROUP BY term, income_band
ORDER BY term, income_band;

-- Q5. Year-over-year growth in lending (LAG window function)
WITH yearly AS (
    SELECT issue_year,
           COUNT(*)                          AS loans,
           ROUND(SUM(funded_amnt) / 1e6, 1)  AS funded_musd,
           ROUND(100.0 * AVG(is_default), 2) AS default_rate_pct
    FROM loans
    GROUP BY issue_year
)
SELECT *,
       ROUND(100.0 * (funded_musd - LAG(funded_musd) OVER (ORDER BY issue_year))
             / LAG(funded_musd) OVER (ORDER BY issue_year), 1) AS funded_growth_pct
FROM yearly
ORDER BY issue_year;

-- Q6. States with the highest default rate (min. 300 loans, HAVING filter)
SELECT addr_state,
       COUNT(*)                          AS loans,
       ROUND(100.0 * AVG(is_default), 2) AS default_rate_pct,
       ROUND(SUM(loss_amount) / 1e3, 0)  AS loss_kusd
FROM loans
GROUP BY addr_state
HAVING COUNT(*) >= 300
ORDER BY default_rate_pct DESC
LIMIT 10;

-- Q7. Highest-risk segments: purpose x grade combinations with at least 100 loans
SELECT purpose, grade,
       COUNT(*)                          AS loans,
       ROUND(100.0 * AVG(is_default), 2) AS default_rate_pct
FROM loans
GROUP BY purpose, grade
HAVING COUNT(*) >= 100
ORDER BY default_rate_pct DESC
LIMIT 10;

-- Q8. Simple risk score: how many red flags does each loan carry?
WITH flagged AS (
    SELECT is_default, loss_amount,
           (int_rate > 15) + (term = 60) + (dti > 20)
         + (purpose = 'small_business') + (inq_last_6mths >= 3) AS red_flags
    FROM loans
)
SELECT red_flags,
       COUNT(*)                                            AS loans,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)  AS pct_of_book,
       ROUND(100.0 * AVG(is_default), 2)                   AS default_rate_pct,
       ROUND(SUM(loss_amount) / 1e6, 2)                    AS loss_musd
FROM flagged
GROUP BY red_flags
ORDER BY red_flags;

-- Q9. Trade-off of rejecting loans at each red-flag threshold (SQL)
WITH thresholds(k) AS (VALUES (1), (2), (3), (4)),
totals AS (
    SELECT COUNT(*) AS all_loans, SUM(is_default) AS all_defaults,
           SUM(1 - is_default) AS all_good, SUM(loss_amount) AS all_loss
    FROM loans
)
SELECT t.k                                                        AS reject_if_flags_at_least,
       COUNT(*)                                                   AS loans_rejected,
       ROUND(100.0 * COUNT(*) / MAX(tt.all_loans), 1)             AS pct_of_book,
       ROUND(100.0 * SUM(l.is_default) / MAX(tt.all_defaults), 1) AS pct_of_defaults_caught,
       ROUND(100.0 * SUM(1 - l.is_default) / MAX(tt.all_good), 1) AS pct_of_good_loans_lost,
       ROUND(SUM(l.loss_amount) / 1e6, 2)                         AS loss_avoided_musd,
       ROUND(SUM(l.interest_earned) / 1e6, 2)                     AS interest_given_up_musd,
       ROUND((SUM(l.loss_amount) - SUM(l.interest_earned)) / 1e6, 2) AS net_impact_musd
FROM thresholds t
JOIN loans l ON l.red_flags >= t.k
CROSS JOIN totals tt
GROUP BY t.k
ORDER BY t.k;
