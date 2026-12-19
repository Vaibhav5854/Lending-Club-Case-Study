# Lending Club Loan Default Analysis

**Python EDA · MySQL · Power BI** | pandas, matplotlib, seaborn · MySQL 8 (Workbench) · Power BI Desktop

## Problem
A consumer lender must decide whether to approve each loan application. Rejecting a good borrower loses business; approving a risky one loses money. This project finds the applicant and loan attributes that best predict **default (charged-off loans)**, so the lender can reduce credit loss.

## Data
Lending Club loans issued 2007-2011: 39,717 loans x 111 columns. After removing running ("Current") loans, empty and leakage columns, missing values and income outliers: **36,439 loans x 37 columns**.

## Key results
- Portfolio: **$393.5M funded, 14.4% default rate, $37.6M principal lost**
- **Grade** is the strongest driver: 5.8% default for grade A vs 33.8% for grade G
- **60-month loans** default 25% of the time vs 11% for 36-month loans
- Interest rate above 17.5%: **32%** default vs 6% below 10%
- **Small business** loans: 27% default, the riskiest purpose
- A simple 5-point **red-flag score** (MySQL) separates risk: 8% default with 0 flags vs ~33% with 3+
- **Business impact:** rejecting 3+ flag loans would avoid $6.9M of losses but give up $9.2M of interest. High-rate loans pay for their risk; **small business loans don't** (about $0.40 net per $100 lent vs $10 for the book)

## Workflow
```
loan.csv ──► Python notebook ──► loans_clean.csv ──► MySQL (lending_club DB) ──► Power BI dashboard
            cleaning + EDA                          queries + reporting views    4 pages, DAX measures
            + business impact
```

## Files
| File | What it is |
|---|---|
| `Lending_Club_Analysis.ipynb` | Python: cleaning, feature engineering, EDA, correlation, business impact, conclusions |
| `loans_clean.csv` | Cleaned data (36,439 rows), the hand-off from Python to MySQL |
| `sql/01_create_database.sql` | Creates the MySQL database and table, loads the CSV |
| `sql/02_analysis_queries.sql` | 10 business questions in SQL (CTEs, window functions RANK/LAG, CASE, HAVING) |
| `sql/03_powerbi_views.sql` | Reporting views that Power BI connects to |
| `powerbi/Lending Club Dashboard.pbip` | The Power BI dashboard (4 pages), connected to the MySQL views |
| `PowerBI_Dashboard_Guide.md` | Step-by-step build of the 4-page dashboard on MySQL, with DAX measures |
| `Lending_Club_Deck.pdf` | Presentation of findings (export from the deck link) |

## How to run
1. `pip install pandas numpy matplotlib seaborn jupyter`, put `loan.csv` next to the notebook and run `Lending_Club_Analysis.ipynb`. It writes `loans_clean.csv`.
2. In MySQL Workbench run `sql/01`, `02` and `03` in order (setup tips in `sql/README.md`).
3. Open `powerbi/Lending Club Dashboard.pbip` in Power BI Desktop, sign in to MySQL and click Refresh (details in `PowerBI_Dashboard_Guide.md`).

## Recommendations
1. Don't auto-reject on risk alone: high-rate loans earn more interest than they lose.
2. Fix small business lending (reprice, collateral or lower limits), the one segment that doesn't pay for its risk.
3. Use the red-flag score to route loans: fast-track 0 flags, manual review for 3+.
4. Watch the pricing of 60-month grade E-G loans (30%+ default).
5. Cap loan amount relative to income for low-income applicants instead of rejecting them.
