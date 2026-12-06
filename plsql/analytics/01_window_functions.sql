/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 01_window_functions.sql - 4 Window-Function Business Analyses
=====================================================================
*/

SHOW CON_NAME;

/*
Analysis 1 (ROW_NUMBER & DENSE_RANK):
What it checks: Top 3 largest defaulted loans inside each loan intent sector.
Decision it supports: Helps managers set maximum loan caps for high-loss sectors.
*/
SELECT intent_name,
       sector_category,
       loan_id,
       grade_code,
       loan_amount,
       loan_percent_income,
       rn AS sector_rank,
       amount_dense_rank
FROM (
    SELECT i.intent_name,
           i.sector_category,
           l.loan_id,
           l.grade_code,
           l.loan_amount,
           l.loan_percent_income,
           ROW_NUMBER() OVER (PARTITION BY i.intent_name ORDER BY l.loan_amount DESC, l.loan_id ASC) AS rn,
           DENSE_RANK() OVER (PARTITION BY i.intent_name ORDER BY l.loan_amount DESC) AS amount_dense_rank
    FROM loans l
    JOIN loan_intents i ON l.intent_code = i.intent_code
    WHERE l.loan_status = 1
)
WHERE rn <= 3
ORDER BY intent_name, rn;

/*
Analysis 2 (AVG OVER PARTITION BY):
What it checks: How each defaulted loan compares to the average loan size of its own credit grade.
Decision it supports: Lets us require senior manager sign-off when a loan sits far above its grade average.
*/
SELECT l.loan_id,
       l.grade_code,
       g.risk_level,
       l.loan_amount,
       ROUND(AVG(l.loan_amount) OVER (PARTITION BY l.grade_code), 2) AS grade_avg_loan,
       ROUND(l.loan_amount - AVG(l.loan_amount) OVER (PARTITION BY l.grade_code), 2) AS variance_from_grade_avg,
       l.loan_percent_income
FROM loans l
JOIN loan_grades g ON l.grade_code = g.grade_code
WHERE l.loan_status = 1
ORDER BY variance_from_grade_avg DESC
FETCH FIRST 15 ROWS ONLY;

/*
Analysis 3 (NTILE + LAG & LEAD):
What it checks: How default rates shift from one loan-size quartile to the previous and next within each grade.
Decision it supports: Pinpoints the exact loan-size tier where default risk jumps inside each grade.
*/
WITH grade_quartiles AS (
    SELECT grade_code,
           loan_amount,
           loan_status,
           NTILE(4) OVER (PARTITION BY grade_code ORDER BY loan_amount) AS size_quartile
    FROM loans
),
quartile_summary AS (
    SELECT grade_code,
           size_quartile,
           COUNT(*) AS loan_count,
           ROUND(AVG(loan_amount), 2) AS avg_amount,
           ROUND(AVG(loan_status) * 100, 2) AS default_rate_pct
    FROM grade_quartiles
    GROUP BY grade_code, size_quartile
)
SELECT grade_code,
       size_quartile,
       loan_count,
       avg_amount,
       default_rate_pct,
       LAG(default_rate_pct)  OVER (PARTITION BY grade_code ORDER BY size_quartile) AS prev_quartile_def_pct,
       LEAD(default_rate_pct) OVER (PARTITION BY grade_code ORDER BY size_quartile) AS next_quartile_def_pct,
       ROUND(default_rate_pct - NVL(LAG(default_rate_pct) OVER (PARTITION BY grade_code ORDER BY size_quartile), default_rate_pct), 2) AS pct_point_jump
FROM quartile_summary
ORDER BY grade_code, size_quartile;

/*
Analysis 4 (SUM OVER ORDER BY):
What it checks: Running total of defaulted exposure and cumulative loss percentage from Grade A through Grade G.
Decision it supports: Guides how much bad-debt reserve capital to hold across credit grades.
*/
WITH grade_losses AS (
    SELECT g.grade_code,
           g.risk_level,
           COUNT(l.loan_id) AS defaulted_loans,
           SUM(l.loan_amount) AS defaulted_exposure
    FROM loans l
    JOIN loan_grades g ON l.grade_code = g.grade_code
    WHERE l.loan_status = 1
    GROUP BY g.grade_code, g.risk_level
)
SELECT grade_code,
       risk_level,
       defaulted_loans,
       defaulted_exposure,
       SUM(defaulted_exposure) OVER (ORDER BY grade_code ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total_exposure,
       ROUND(
           SUM(defaulted_exposure) OVER (ORDER BY grade_code ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
           / SUM(defaulted_exposure) OVER () * 100,
           2
       ) AS cumulative_loss_pct
FROM grade_losses
ORDER BY grade_code;
