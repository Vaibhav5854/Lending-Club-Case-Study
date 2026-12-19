# Power BI Dashboard Guide: Lending Club Loan Default

This guide builds a 4-page dashboard on top of the **MySQL `lending_club` database** (made by the scripts in `sql/`). Power BI reads the views from `sql/03_powerbi_views.sql`, so the SQL layer and the dashboard always agree. It takes about 1 to 2 hours in Power BI Desktop (free).

Order of work: notebook → `loans_clean.csv` → MySQL scripts 01, 02, 03 → this guide.

> **Ready-made dashboard:** `powerbi/Lending Club Dashboard.pbip` already contains everything below (model, DAX measures, 4 pages). Run the MySQL scripts first, then double-click the .pbip, enter your MySQL user and password when asked, and click **Refresh**. If your MySQL server is not on `localhost`, change it in **Transform data > Edit parameters** (`MySQLServer`, `MySQLDatabase`). Save it as a .pbix with **File > Save as** if you want a single file. The rest of this guide explains how it was built, so you can rebuild or change it yourself.

Target numbers to check your work against: **36,439 loans · $393.5M funded · 14.35% default rate · $37.6M principal lost · $77.6M interest earned**.

---

## 1. Connect Power BI to MySQL

1. Make sure the MySQL server is running and scripts `01_create_database.sql` and `03_powerbi_views.sql` have been run in MySQL Workbench.
2. In Power BI Desktop: **Home > Get data > More... > Database > MySQL database**.
   - Server: `localhost` (or `localhost:3306`)
   - Database: `lending_club`
   - If Power BI says a driver is missing, install **MySQL Connector/NET** from dev.mysql.com, restart Power BI and try again.
3. Sign in with **Database** credentials: the same user and password you use in MySQL Workbench (for example `root`).
4. In the Navigator, tick these views and click **Transform Data**:

| View | Used for |
|---|---|
| `lending_club.vw_loans` | the main table, one row per loan (rename the query to **Loans**) |
| `lending_club.vw_purpose_summary` | net return per $100 by purpose (rename to **PurposeSummary**) |
| `lending_club.vw_redflag_impact` | the rejection-rule trade-off (rename to **RedFlagImpact**) |

5. In Power Query check the types: `issue_d` = Date; money and rate columns = Decimal number; `term`, `is_default`, `red_flags` = Whole number. MySQL usually sets these correctly. Then **Close & Apply**.
6. Choose **Import** mode (not DirectQuery): 36k rows is small and Import makes every visual instant. After changing data in MySQL, press **Refresh** in Power BI.

### Sort the band columns in the right order
Text bands sort alphabetically by default ("100k+" before "20-40k"). Fix it once in Power Query with **Add Column > Conditional Column**, for example `income_band_order`: 0-20k = 1, 20-40k = 2, 40-60k = 3, 60-80k = 4, 80-100k = 5, 100k+ = 6. Then in Data view, select `income_band` and use **Column tools > Sort by column > income_band_order**. Repeat for `int_rate_band`, `loan_amnt_band`, `dti_band` and `emp_length_band`.

---

## 2. DAX measures

In **Modeling > New measure**, create each of these (put them in a display folder called *Measures*):

```DAX
Total Loans = COUNTROWS ( Loans )

Funded Amount = SUM ( Loans[funded_amnt] )

Defaulted Loans = SUM ( Loans[is_default] )

Default Rate = DIVIDE ( [Defaulted Loans], [Total Loans] )

Principal Lost = SUM ( Loans[loss_amount] )

Loss Rate = DIVIDE ( [Principal Lost], [Funded Amount] )

Avg Interest Rate = AVERAGE ( Loans[int_rate] ) / 100

Avg Loan Amount = AVERAGE ( Loans[loan_amnt] )

Interest Earned = SUM ( Loans[interest_earned] )

Net Contribution = [Interest Earned] - [Principal Lost]

Net per 100 Lent = DIVIDE ( [Net Contribution], [Funded Amount] ) * 100

Default Rate vs Avg =
VAR Overall = CALCULATE ( [Default Rate], ALL ( Loans ) )
RETURN [Default Rate] - Overall
```

**Red-flag risk score:** the `red_flags` column already comes from MySQL, and `red_flag_group` (0, 1, 2, 3+) is ready for charts. For reference, the same logic as a DAX calculated *column* would be:

```DAX
Red Flags =
    ( Loans[int_rate] > 15 )
  + ( Loans[term] = 60 )
  + ( Loans[dti] > 20 )
  + ( Loans[purpose] = "small_business" )
  + ( Loans[inq_last_6mths] >= 3 )
```

Format: `Interest Earned` and `Net Contribution` like `Principal Lost`; `Net per 100 Lent` as Currency, 1 decimal; `Default Rate`, `Loss Rate`, `Avg Interest Rate` and `Default Rate vs Avg` as **Percentage, 1 decimal**; `Funded Amount` and `Principal Lost` as **Currency, display units Millions**.

---

## 3. Page layouts

Use one theme everywhere: blue `#257de0` for normal bars, orange `#f47230` to highlight the riskiest bar, grey `#9c9c9c` for reference lines, white background. (**View > Themes > Customize current theme** to set the first two data colors.)

### Page 1: Portfolio Overview
| Position | Visual | Fields |
|---|---|---|
| Top row | 4 **Card** visuals | Total Loans, Funded Amount, Default Rate, Principal Lost |
| Middle left | **Clustered column** | X: `issue_year`; Y: Funded Amount (keep Default Rate on its own chart rather than a second axis) |
| Middle right | **Line chart** | X: `issue_year`; Y: Default Rate |
| Bottom left | **Donut** | Legend: `loan_status`; Values: Total Loans |
| Bottom right | **Clustered bar** | Y: `purpose`; X: Total Loans (sorted descending) |
| Left edge | **Slicers** | `grade`, `term`, `home_ownership`, `issue_year` |

### Page 2: Risk Drivers
| Position | Visual | Fields |
|---|---|---|
| Top left | **Clustered column** | X: `grade`; Y: Default Rate (add an average line in the Analytics pane) |
| Top right | **Clustered column** | X: `int_rate_band`; Y: Default Rate |
| Middle left | **Clustered bar** | Y: `purpose`; X: Default Rate, sorted descending |
| Middle right | **Clustered column** | X: `income_band`; Y: Default Rate |
| Bottom | **Matrix** | Rows: `grade`; Columns: `term`; Values: Default Rate. Turn on **Conditional formatting > Background color** (white to orange) to make it a heatmap |

Tip: for the highlight colour, use **Format > Columns > Conditional formatting (fx) > Rules**: Default Rate >= 0.25 shows orange, otherwise blue.

### Page 3: Geography and Risk Score
| Position | Visual | Fields |
|---|---|---|
| Left | **Filled map** (or Shape map) | Location: `addr_state`; Color saturation: Default Rate |
| Top right | **Table** | `addr_state`, Total Loans, Default Rate, Principal Lost; visual-level filter Total Loans >= 300, sorted by Default Rate |
| Bottom right | **Clustered column** | X: `red_flags`; Y: Default Rate, with Total Loans in the tooltip |
| Bottom | **Card** + text box | Key message: "Loans with 3+ red flags default 4x as often as loans with none" |

### Page 4: Business Impact
| Position | Visual | Fields |
|---|---|---|
| Top row | 3 **Card** visuals | Interest Earned, Principal Lost, Net Contribution |
| Middle left | **Clustered column** | From **RedFlagImpact**: X: `reject_if_flags_at_least`; Y: `loss_avoided` and `interest_given_up` side by side. The orange bar is taller at every threshold: rejecting costs more than it saves |
| Middle right | **Clustered bar** | From **PurposeSummary**: Y: `purpose`; X: `net_per_100_lent`, sorted ascending (small business sits near $0.4 vs about $10 for the book) |
| Bottom | **Table** | RedFlagImpact: all columns, `net_impact` formatted as currency with conditional font colour (negative = orange) |

---

## 4. Finishing touches

- Add a title text box on every page and a small "Data: Lending Club 2007-2011, completed loans only" footnote.
- **View > Sync slicers** so the Page 1 slicers also filter Pages 2 and 3.
- Add **tooltips** that show Total Loans and Principal Lost on every bar.
- Save as `Lending_Club_Dashboard.pbix`.
- For GitHub and LinkedIn: **File > Export > Export to PDF**, plus a screenshot of each page (put them in an `images/` folder and show them in your README).

## 5. Checklist against the notebook

| Check | Expected |
|---|---|
| Default rate, grade A | 5.8% |
| Default rate, grade G | 33.8% |
| Default rate, 60-month term | 25.2% |
| Default rate, small business | 27.1% |
| Loans with 0 red flags | 17,466 (8.3% default) |
| Net Contribution, whole book | $40.0M |
| Reject 3+ flags: loss avoided / interest given up | $6.9M / $9.2M |
| Small business net per $100 lent | $0.36 |
