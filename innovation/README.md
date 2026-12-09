# Phase VII Innovation - Live Credit Risk & Security Audit Dashboard (Power BI)

- **Student Name:** Turashimye Kundwa Dorian
- **Student ID:** 29540
- **Group:** Group B (Tuesday - TUE)
- **Course:** INSY 8311 – Database Development with PL/SQL
- **PDB:** `tue_29540_dorian_creditrisk_db`
- **Innovation Option:** Analytics dashboard (the same option I named in Phase 0)

---

## 1. What My Dashboard Does
In my Phase 0 proposal, I explained that many SACCOs and microfinance lenders still follow their loans in spreadsheets, so managers cannot see default rates as they change and cannot tell if someone tried to get around the lending rules. To fix this, I connected Microsoft Power BI Desktop directly to my Oracle PDB (`tue_29540_dorian_creditrisk_db`). The dashboard reads live data from my views, so every refresh shows what is really inside the database. It has two pages:

1. **Page 1 – Credit Risk & Default KPIs:** Shows the total number of loans (about `32K`, from the `32,409` clean rows I loaded in Phase IV plus my Phase V test loans), total loan exposure, the overall default rate, and the average debt-to-income (DTI) ratio. It also has a bar chart of default rate by loan intent and a column chart comparing total vs. defaulted loans for each credit grade (`A`–`G`). A loan officer can filter everything by lending sector (`SECTOR_CATEGORY`), credit grade (`GRADE_CODE`), and home ownership (`HOME_OWNERSHIP`).
2. **Page 2 – Live Security & Trigger Audit Monitor:** Reads `SECURITY_AUDIT_LOG` through `VW_BI_SECURITY_SUMMARY` and shows how many `ALLOWED` and `DENIED` attempts my Phase VI triggers recorded, a stacked bar chart by operation type (`INSERT`, `UPDATE`, `DELETE`), and the full audit log sorted newest first. This is where a risk auditor can see every attempt that was blocked on a weekday, on a public holiday, for a loan with DTI above `0.50`, or because of a SQL injection attempt.

The dashboard only **shows** the data. All the business rules still live inside Oracle PL/SQL (`trg_loans_security_compound`, `pkg_credit_risk`, `proc_safe_search_loans`), so nothing done in Power BI can skip them.

---

## 2. Tools and Versions
- **Dashboard Tool:** Microsoft Power BI Desktop (x64) `2.160.1151.0`
- **Oracle Driver:** Oracle Client for Microsoft Tools (64-bit) `19.32`
- **Database:** Oracle Database 21c Express Edition – `localhost:1521/tue_29540_dorian_creditrisk_db`
- **Views the Dashboard Reads:**
  - `VW_LOAN_PORTFOLIO_REPORT` and `VW_SECTOR_DEFAULT_SUMMARY` (built in Phase IV – [`database/ddl/04_views.sql`](../database/ddl/04_views.sql))
  - `VW_BI_RISK_REVIEWS` and `VW_BI_SECURITY_SUMMARY` (built for this phase – [`bi_views_setup.sql`](bi_views_setup.sql))
- **Report File:** [`creditRisk_dashboard.pbix`](creditRisk_dashboard.pbix)

---

## 3. How to Connect It to My PDB and Run It
1. Make sure the Oracle listener is running and my PDB is open:
   ```sql
   ALTER PLUGGABLE DATABASE tue_29540_dorian_creditrisk_db OPEN;
   ```
2. Connect as `dorian_admin` and run [`plsql/triggers/05_security_roles_and_sqli.sql`](../plsql/triggers/05_security_roles_and_sqli.sql) first (it creates `role_risk_auditor` and `auditor_user`), then run [`bi_views_setup.sql`](bi_views_setup.sql) to create the two BI views and grant `SELECT` on them to `role_risk_auditor`.
3. Open `innovation/creditRisk_dashboard.pbix` in Power BI Desktop (64-bit).
4. Go to **File → Options and settings → Data source settings**, select `localhost:1521/tue_29540_dorian_creditrisk_db`, and click **Edit Permissions → Edit** under Credentials.
5. Choose **Database** authentication and enter:
   - **User name:** `auditor_user`
   - **Password:** `<your_password>`
6. Click **Save → Close**, then click **Refresh** on the **Home** ribbon to load the live data from Oracle.

> I never commit real passwords to GitHub. Use the password you set when you created `auditor_user`.

---

## 4. How the Dashboard Stays Secure
I did not connect Power BI as the schema owner (`dorian_admin`). Instead, it signs in as **`auditor_user`**, which only has the **`role_risk_auditor`** role I created in Phase VI:

- **Read-only access:** `role_risk_auditor` only has `CREATE SESSION` and `SELECT` on my reporting views (`VW_LOAN_PORTFOLIO_REPORT`, `VW_SECTOR_DEFAULT_SUMMARY`, `VW_CREDIT_AUDIT_READONLY`, `VW_BI_RISK_REVIEWS`, `VW_BI_SECURITY_SUMMARY`) and on `SECURITY_AUDIT_LOG`. The BI views are created `WITH READ ONLY`.
- **No way around my triggers:** `auditor_user` has no `INSERT`, `UPDATE`, `DELETE`, or `ALTER` privilege on `LOANS`, `BORROWERS`, `LOAN_RISK_REVIEWS`, `HOLIDAYS`, or `SECURITY_AUDIT_LOG`, so Oracle rejects any write it tries with a privilege error (I showed this in [`screenshots/phase6/03_unprivileged_user_blocked.png`](../screenshots/phase6/03_unprivileged_user_blocked.png)). It also cannot run `pkg_security_ctx`, so it cannot change the test date used by my weekday/holiday rule. Even while the dashboard is open, my weekday/holiday rule, the `0.50` DTI limit, and the autonomous audit logging keep working inside Oracle.

---

## 5. Screenshots

### Power BI Connected to My PDB (`localhost:1521/tue_29540_dorian_creditrisk_db`)
![Power BI Oracle Connection](screenshots/01_powerbi_oracle_connection.png)

### Proof That Power BI Signs In as `auditor_user`
While Power BI was refreshing, I ran this query in SQL Developer as `dorian_admin`. Every Power BI session (`Microsoft.Mashup.Container.NetFX45.exe`) is logged in as `AUDITOR_USER`, and the only `DORIAN_ADMIN` session is my own SQL Developer window:

```sql
SELECT username, program, machine, logon_time
FROM   v$session
WHERE  username IN ('AUDITOR_USER', 'DORIAN_ADMIN')
ORDER  BY logon_time DESC;
```

![Power BI sessions logged in as auditor_user](screenshots/04_auditor_user_session.png)

### Page 1 – Credit Risk & Default KPIs
![Credit Risk & Default KPIs](screenshots/02_dashboard_credit_kpis.png)

### Page 2 – Live Security & Trigger Audit Monitor
![Live Security & Trigger Audit Monitor](screenshots/03_dashboard_security_audit.png)
