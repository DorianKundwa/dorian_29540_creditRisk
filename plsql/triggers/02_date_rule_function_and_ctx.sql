/*
=====================================================================
Student Name : Turashimye Kundwa Dorian
Student ID   : 29540
Group        : Group B (Tuesday - TUE)
Project Name : Credit Risk Monitoring and Default Alert System (creditRisk)
Script       : 02_date_rule_function_and_ctx.sql - Test date context & restriction check function
=====================================================================
*/

-- 1. Session context package so we can test weekend and holiday rules on a normal weekday
CREATE OR REPLACE PACKAGE pkg_security_ctx AS
    PROCEDURE set_test_date(p_date IN DATE);
    PROCEDURE reset_test_date;
    FUNCTION  get_effective_date RETURN DATE;
END pkg_security_ctx;
/

CREATE OR REPLACE PACKAGE BODY pkg_security_ctx AS
    g_test_date DATE := NULL; -- NULL means use real SYSDATE

    PROCEDURE set_test_date(p_date IN DATE) IS
    BEGIN
        g_test_date := p_date;
    END set_test_date;

    PROCEDURE reset_test_date IS
    BEGIN
        g_test_date := NULL;
    END reset_test_date;

    FUNCTION get_effective_date RETURN DATE IS
    BEGIN
        RETURN NVL(g_test_date, SYSDATE);
    END get_effective_date;
END pkg_security_ctx;
/

-- 2. Check whether the effective date is a weekday or an upcoming-month public holiday
CREATE OR REPLACE FUNCTION fn_check_dml_restriction (
    p_check_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
    v_eff_date     DATE := TRUNC(NVL(p_check_date, pkg_security_ctx.get_effective_date));
    v_window_start DATE := TRUNC(SYSDATE);
    v_window_end   DATE := ADD_MONTHS(TRUNC(SYSDATE), 1);
    v_day_abbr     VARCHAR2(10);
    v_day_full     VARCHAR2(20);
    v_holiday_name holidays.holiday_name%TYPE;
BEGIN
    -- Force English day names so the check works regardless of locale
    v_day_abbr := TO_CHAR(v_eff_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH');
    v_day_full := TRIM(TO_CHAR(v_eff_date, 'DAY', 'NLS_DATE_LANGUAGE=ENGLISH'));

    -- Check 1: Public holiday inside the upcoming 1-month window
    BEGIN
        SELECT holiday_name
        INTO v_holiday_name
        FROM holidays
        WHERE TRUNC(holiday_date) = v_eff_date
          AND is_public = 'Y'
          AND TRUNC(holiday_date) BETWEEN v_window_start AND v_window_end;

        RETURN 'DENIED: Modifications are blocked on public holiday (' ||
               v_holiday_name || ' - ' || TO_CHAR(v_eff_date, 'YYYY-MM-DD') || ').';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            NULL;
    END;

    -- Check 2: Weekday (Monday through Friday)
    IF v_day_abbr IN ('MON', 'TUE', 'WED', 'THU', 'FRI') THEN
        RETURN 'DENIED: Modifications are prohibited on weekdays (' ||
               v_day_full || ', ' || TO_CHAR(v_eff_date, 'YYYY-MM-DD') ||
               '). DML is permitted only on non-holiday weekends.';
    END IF;

    RETURN 'ALLOWED';
EXCEPTION
    WHEN OTHERS THEN
        RETURN 'DENIED: Security check error - ' || SQLERRM;
END fn_check_dml_restriction;
/
SHOW ERRORS FUNCTION fn_check_dml_restriction;

-- Quick check across Wednesday, Saturday, and Boxing Day Saturday
SELECT fn_check_dml_restriction(DATE '2026-12-02') AS wednesday_check,
       fn_check_dml_restriction(DATE '2026-12-05') AS saturday_check,
       fn_check_dml_restriction(DATE '2026-12-26') AS holiday_sat_check
FROM dual;
