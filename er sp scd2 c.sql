CREATE OR REPLACE PROCEDURE SP_SCD2_CUSTOMER
AS
    v_insert_count NUMBER := 0;
    v_update_count NUMBER := 0;
    v_scd1_count   NUMBER := 0;
BEGIN

    -- ============================================================
    -- STEP 1: SCD TYPE 2 — Close old rows where tracked fields changed
    -- ============================================================

    UPDATE DIM_CUSTOMER d
    SET EXPIRY_DATE = SYSDATE,
        IS_CURRENT  = 'N'
    WHERE d.IS_CURRENT = 'Y'
    AND EXISTS (
        SELECT 1 FROM ER_CUSTOMERS e
        WHERE e.CUSTOMER_ID = d.CUSTOMER_ID
        AND (NVL(e.CITY,'X') != NVL(d.CITY,'X')
             OR NVL(e.STATE,'X') != NVL(d.STATE,'X')
             OR NVL(e.COUNTRY,'X') != NVL(d.COUNTRY,'X')
             OR NVL(e.EMAIL,'X') != NVL(d.EMAIL,'X')
             OR NVL(e.PHONE,'X') != NVL(d.PHONE,'X'))
    );

    v_update_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('DIM_CUSTOMER', 'SCD2_CLOSE', 'BATCH', SYSDATE, v_update_count || ' old customer versions closed');

    -- ============================================================
    -- STEP 2: SCD TYPE 2 — Insert new rows for changed customers
    -- ============================================================

    INSERT INTO DIM_CUSTOMER (CUSTOMER_ID, CUSTOMER_NAME, EMAIL, PHONE, CITY, STATE, COUNTRY, SIGNUP_DATE, TENURE_YEARS, IS_ACTIVE, EFFECTIVE_DATE, EXPIRY_DATE, IS_CURRENT)
    SELECT e.CUSTOMER_ID,
           e.CUSTOMER_NAME,
           e.EMAIL,
           e.PHONE,
           e.CITY,
           e.STATE,
           e.COUNTRY,
           e.SIGNUP_DATE,
           FN_CALC_TENURE(e.SIGNUP_DATE),
           FN_CALC_IS_ACTIVE(e.CUSTOMER_ID),
           SYSDATE,
           TO_DATE('31-DEC-9999','DD-MON-YYYY'),
           'Y'
    FROM ER_CUSTOMERS e
    WHERE EXISTS (
        SELECT 1 FROM DIM_CUSTOMER d
        WHERE d.CUSTOMER_ID = e.CUSTOMER_ID
        AND d.IS_CURRENT = 'N'
        AND d.EXPIRY_DATE >= SYSDATE - 1
    )
    AND NOT EXISTS (
        SELECT 1 FROM DIM_CUSTOMER d
        WHERE d.CUSTOMER_ID = e.CUSTOMER_ID
        AND d.IS_CURRENT = 'Y'
    );

    v_insert_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('DIM_CUSTOMER', 'SCD2_INSERT', 'BATCH', SYSDATE, v_insert_count || ' new customer versions created');

    -- ============================================================
    -- STEP 3: SCD TYPE 1 — Update name, tenure, is_active in place
    -- ============================================================

    UPDATE DIM_CUSTOMER d
    SET CUSTOMER_NAME = (SELECT CUSTOMER_NAME FROM ER_CUSTOMERS e WHERE e.CUSTOMER_ID = d.CUSTOMER_ID),
        TENURE_YEARS  = (SELECT FN_CALC_TENURE(SIGNUP_DATE) FROM ER_CUSTOMERS e WHERE e.CUSTOMER_ID = d.CUSTOMER_ID),
        IS_ACTIVE     = (SELECT FN_CALC_IS_ACTIVE(CUSTOMER_ID) FROM ER_CUSTOMERS e WHERE e.CUSTOMER_ID = d.CUSTOMER_ID)
    WHERE d.IS_CURRENT = 'Y'
    AND EXISTS (
        SELECT 1 FROM ER_CUSTOMERS e
        WHERE e.CUSTOMER_ID = d.CUSTOMER_ID
        AND (e.CUSTOMER_NAME != d.CUSTOMER_NAME)
    );

    v_scd1_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('DIM_CUSTOMER', 'SCD1_UPDATE', 'BATCH', SYSDATE, v_scd1_count || ' customer names updated in place');

    COMMIT;

END;
/



EXEC SP_SCD2_CUSTOMER;

-- Show all versions of a specific customer
SELECT CUSTOMER_KEY, CUSTOMER_ID, CUSTOMER_NAME, CITY, STATE, 
       EFFECTIVE_DATE, EXPIRY_DATE, IS_CURRENT
FROM DIM_CUSTOMER
WHERE CUSTOMER_ID = 1
ORDER BY EFFECTIVE_DATE;

-- Simulate a customer changing city
UPDATE ER_CUSTOMERS SET CITY = 'Chicago', UPDATED_AT = SYSDATE WHERE CUSTOMER_ID = 1;
COMMIT;

-- Run SCD2
EXEC SP_SCD2_CUSTOMER;

-- Check two versions now exist
SELECT CUSTOMER_KEY, CUSTOMER_ID, CUSTOMER_NAME, CITY, STATE, 
       EFFECTIVE_DATE, EXPIRY_DATE, IS_CURRENT
FROM DIM_CUSTOMER
WHERE CUSTOMER_ID = 1
ORDER BY EFFECTIVE_DATE;