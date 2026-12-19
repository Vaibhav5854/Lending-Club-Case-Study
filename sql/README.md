# MySQL scripts

Run these in **MySQL Workbench** (MySQL 8.0 or later), in order:

| Script | What it does |
|---|---|
| `01_create_database.sql` | Creates the `lending_club` database and `loans` table, then loads `loans_clean.csv` |
| `02_analysis_queries.sql` | 10 business questions: KPIs, grade, purpose ranking, YoY growth, states, risk segments, red-flag score, rejection trade-off, net return by purpose |
| `03_powerbi_views.sql` | Views that Power BI reads: `vw_loans`, `vw_grade_summary`, `vw_purpose_summary`, `vw_redflag_impact` |

Expected result after script 01: **36,439 rows, 5,229 defaults**.

## If the CSV load fails

`LOAD DATA LOCAL INFILE` is off by default. Two switches turn it on:

1. **Server:** run once as root: `SET GLOBAL local_infile = 1;`
2. **Workbench connection:** Home screen → right-click your connection → **Edit Connection** → **Advanced** tab → in **Others** add the line `OPT_LOCAL_INFILE=1` → reconnect.

Also check the path in script 01 matches where `loans_clean.csv` is, with forward slashes (`C:/lending club/loans_clean.csv`).

**No admin rights?** Run only the `CREATE DATABASE` and `CREATE TABLE` part of script 01, then right-click the `loans` table → **Table Data Import Wizard** → pick `loans_clean.csv` → "Use existing table". It is slower (a few minutes) but needs no settings.

All queries were tested on MySQL 8.0 against this data.
