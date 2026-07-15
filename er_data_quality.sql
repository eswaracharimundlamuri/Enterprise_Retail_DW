-- ============================================================
-- Enterprise Retail - Data Quality Framework (Phase 9)
-- File: er_data_quality.sql
-- Description: Data Quality Check Procedure and Summary Report
-- ============================================================

-- ============================================================
-- STEP 1: Create Data Quality Results Table
-- ============================================================

CREATE TABLE ER_DATA_QUALITY_RESULTS (
    CHECK_ID        NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    CHECK_CATEGORY  VARCHAR2(100)   NOT NULL,
    TABLE_NAME      VARCHAR2(100)   NOT NULL,
    CHECK_NAME      VARCHAR2(200)   NOT NULL,
    FAILED_COUNT    NUMBER          NOT NULL,
    CHECK_STATUS    VARCHAR2(20)    NOT NULL,
    CHECKED_AT      DATE            DEFAULT SYSDATE,
    REMARKS         VARCHAR2(500)
);
/

-- ============================================================
-- STEP 2: Data Quality Check Procedure
-- ============================================================

CREATE OR REPLACE PROCEDURE SP_DATA_QUALITY_CHECK
AS
    v_count NUMBER;
BEGIN

    -- Clear previous results
    DELETE FROM ER_DATA_QUALITY_RESULTS;

    -- ============================================================
    -- CHECK 1: DUPLICATE RECORDS
    -- ============================================================

    -- 1.1 Duplicate customers
    SELECT COUNT(*) INTO v_count
    FROM (
        SELECT CUSTOMER_ID FROM ER_CUSTOMERS
        GROUP BY CUSTOMER_ID
        HAVING COUNT(*) > 1
    );

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('DUPLICATE', 'ER_CUSTOMERS', 'Duplicate customer IDs', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' duplicate customer IDs found');

    -- 1.2 Duplicate products
    SELECT COUNT(*) INTO v_count
    FROM (
        SELECT PRODUCT_ID FROM ER_PRODUCTS
        GROUP BY PRODUCT_ID
        HAVING COUNT(*) > 1
    );

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('DUPLICATE', 'ER_PRODUCTS', 'Duplicate product IDs', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' duplicate product IDs found');

    -- 1.3 Duplicate orders
    SELECT COUNT(*) INTO v_count
    FROM (
        SELECT ORDER_ID FROM ER_ORDERS
        GROUP BY ORDER_ID
        HAVING COUNT(*) > 1
    );

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('DUPLICATE', 'ER_ORDERS', 'Duplicate order IDs', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' duplicate order IDs found');

    -- 1.4 Duplicate stores
    SELECT COUNT(*) INTO v_count
    FROM (
        SELECT STORE_ID FROM ER_STORES
        GROUP BY STORE_ID
        HAVING COUNT(*) > 1
    );

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('DUPLICATE', 'ER_STORES', 'Duplicate store IDs', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' duplicate store IDs found');

    -- 1.5 Duplicate returns
    SELECT COUNT(*) INTO v_count
    FROM (
        SELECT RETURN_ID FROM ER_RETURNS
        GROUP BY RETURN_ID
        HAVING COUNT(*) > 1
    );

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('DUPLICATE', 'ER_RETURNS', 'Duplicate return IDs', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' duplicate return IDs found');

    -- 1.6 Duplicate customer emails
    SELECT COUNT(*) INTO v_count
    FROM (
        SELECT EMAIL FROM ER_CUSTOMERS
        WHERE EMAIL IS NOT NULL
        GROUP BY EMAIL
        HAVING COUNT(*) > 1
    );

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('DUPLICATE', 'ER_CUSTOMERS', 'Duplicate customer emails', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' duplicate emails found');

    -- ============================================================
    -- CHECK 2: MISSING CUSTOMER IDS
    -- ============================================================

    -- 2.1 Orders with null customer_id
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS WHERE CUSTOMER_ID IS NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('MISSING_ID', 'ER_ORDERS', 'Orders with null customer ID', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders have null customer ID');

    -- 2.2 Orders with customer_id not in ER_CUSTOMERS
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS o
    WHERE NOT EXISTS (
        SELECT 1 FROM ER_CUSTOMERS c WHERE c.CUSTOMER_ID = o.CUSTOMER_ID
    )
    AND o.CUSTOMER_ID IS NOT NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('MISSING_ID', 'ER_ORDERS', 'Orders with invalid customer ID reference', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders reference non-existent customer');

    -- ============================================================
    -- CHECK 3: INVALID PRODUCT REFERENCES
    -- ============================================================

    -- 3.1 Orders with null product_id
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS WHERE PRODUCT_ID IS NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('INVALID_REF', 'ER_ORDERS', 'Orders with null product ID', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders have null product ID');

    -- 3.2 Orders with product_id not in ER_PRODUCTS
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS o
    WHERE NOT EXISTS (
        SELECT 1 FROM ER_PRODUCTS p WHERE p.PRODUCT_ID = o.PRODUCT_ID
    )
    AND o.PRODUCT_ID IS NOT NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('INVALID_REF', 'ER_ORDERS', 'Orders with invalid product ID reference', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders reference non-existent product');

    -- 3.3 Orders with store_id not in ER_STORES
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS o
    WHERE NOT EXISTS (
        SELECT 1 FROM ER_STORES s WHERE s.STORE_ID = o.STORE_ID
    )
    AND o.STORE_ID IS NOT NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('INVALID_REF', 'ER_ORDERS', 'Orders with invalid store ID reference', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders reference non-existent store');

    -- 3.4 Returns with order_id not in ER_ORDERS
    SELECT COUNT(*) INTO v_count
    FROM ER_RETURNS r
    WHERE NOT EXISTS (
        SELECT 1 FROM ER_ORDERS o WHERE o.ORDER_ID = r.ORDER_ID
    )
    AND r.ORDER_ID IS NOT NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('INVALID_REF', 'ER_RETURNS', 'Returns with invalid order ID reference', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' returns reference non-existent order');

    -- ============================================================
    -- CHECK 4: REVENUE MISMATCHES
    -- ============================================================

    -- 4.1 Total amount mismatch
    SELECT COUNT(*) INTO v_count
    FROM FACT_SALES WHERE TOTAL_AMOUNT != QUANTITY * UNIT_PRICE;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('REVENUE_MISMATCH', 'FACT_SALES', 'Total amount mismatch with quantity x unit price', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' records with total amount mismatch');

    -- 4.2 Net amount mismatch
    SELECT COUNT(*) INTO v_count
    FROM FACT_SALES WHERE NET_AMOUNT != TOTAL_AMOUNT - DISCOUNT_AMOUNT;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('REVENUE_MISMATCH', 'FACT_SALES', 'Net amount mismatch with total minus discount', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' records with net amount mismatch');

    -- 4.3 Negative revenue
    SELECT COUNT(*) INTO v_count
    FROM FACT_SALES WHERE NET_AMOUNT < 0 OR TOTAL_AMOUNT < 0;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('REVENUE_MISMATCH', 'FACT_SALES', 'Negative revenue records', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' records with negative revenue');

    -- 4.4 Selling price less than cost price
    SELECT COUNT(*) INTO v_count
    FROM ER_PRODUCTS WHERE SELLING_PRICE < COST_PRICE;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('REVENUE_MISMATCH', 'ER_PRODUCTS', 'Selling price less than cost price', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' products with selling less than cost');

    -- 4.5 Refund exceeds order total
    SELECT COUNT(*) INTO v_count
    FROM ER_RETURNS r
    JOIN ER_ORDERS o ON o.ORDER_ID = r.ORDER_ID
    WHERE r.REFUND_AMOUNT > (o.QUANTITY * o.UNIT_PRICE);

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('REVENUE_MISMATCH', 'ER_RETURNS', 'Refund amount exceeds order total', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' returns with refund exceeding order total');

    -- ============================================================
    -- CHECK 5: INVALID DATES
    -- ============================================================

    -- 5.1 Future order dates
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS WHERE ORDER_DATE > SYSDATE;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('INVALID_DATE', 'ER_ORDERS', 'Future order dates', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders with future dates');

    -- 5.2 Future signup dates
    SELECT COUNT(*) INTO v_count
    FROM ER_CUSTOMERS WHERE SIGNUP_DATE > SYSDATE;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('INVALID_DATE', 'ER_CUSTOMERS', 'Future signup dates', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' customers with future signup dates');

    -- 5.3 Future return dates
    SELECT COUNT(*) INTO v_count
    FROM ER_RETURNS WHERE RETURN_DATE > SYSDATE;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('INVALID_DATE', 'ER_RETURNS', 'Future return dates', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' returns with future dates');

    -- 5.4 Return date before order date
    SELECT COUNT(*) INTO v_count
    FROM ER_RETURNS r
    JOIN ER_ORDERS o ON o.ORDER_ID = r.ORDER_ID
    WHERE r.RETURN_DATE < o.ORDER_DATE;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('INVALID_DATE', 'ER_RETURNS', 'Return date before order date', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' returns with date before order date');

    -- 5.5 Order date before customer signup date
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS o
    JOIN ER_CUSTOMERS c ON c.CUSTOMER_ID = o.CUSTOMER_ID
    WHERE o.ORDER_DATE < c.SIGNUP_DATE;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('INVALID_DATE', 'ER_ORDERS', 'Order date before customer signup date', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders placed before customer signup');

    -- 5.6 Order date before store opening date
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS o
    JOIN ER_STORES s ON s.STORE_ID = o.STORE_ID
    WHERE o.ORDER_DATE < s.OPENING_DATE;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('INVALID_DATE', 'ER_ORDERS', 'Order date before store opening date', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders placed before store opening');

    -- ============================================================
    -- CHECK 6: NULL CRITICAL FIELDS
    -- ============================================================

    -- 6.1 Null customer name
    SELECT COUNT(*) INTO v_count
    FROM ER_CUSTOMERS WHERE CUSTOMER_NAME IS NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('NULL_FIELD', 'ER_CUSTOMERS', 'Null customer name', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' customers with null name');

    -- 6.2 Null customer country
    SELECT COUNT(*) INTO v_count
    FROM ER_CUSTOMERS WHERE COUNTRY IS NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('NULL_FIELD', 'ER_CUSTOMERS', 'Null customer country', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' customers with null country');

    -- 6.3 Null product name
    SELECT COUNT(*) INTO v_count
    FROM ER_PRODUCTS WHERE PRODUCT_NAME IS NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('NULL_FIELD', 'ER_PRODUCTS', 'Null product name', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' products with null name');

    -- 6.4 Null category
    SELECT COUNT(*) INTO v_count
    FROM ER_PRODUCTS WHERE CATEGORY IS NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('NULL_FIELD', 'ER_PRODUCTS', 'Null product category', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' products with null category');

    -- 6.5 Null order date
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS WHERE ORDER_DATE IS NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('NULL_FIELD', 'ER_ORDERS', 'Null order date', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders with null date');

    -- 6.6 Null order status
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS WHERE ORDER_STATUS IS NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('NULL_FIELD', 'ER_ORDERS', 'Null order status', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders with null status');

    -- 6.7 Null quantity or unit price
    SELECT COUNT(*) INTO v_count
    FROM ER_ORDERS WHERE QUANTITY IS NULL OR UNIT_PRICE IS NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('NULL_FIELD', 'ER_ORDERS', 'Null quantity or unit price', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' orders with null quantity or price');

    -- 6.8 Null return date
    SELECT COUNT(*) INTO v_count
    FROM ER_RETURNS WHERE RETURN_DATE IS NULL;

    INSERT INTO ER_DATA_QUALITY_RESULTS (CHECK_CATEGORY, TABLE_NAME, CHECK_NAME, FAILED_COUNT, CHECK_STATUS, REMARKS)
    VALUES ('NULL_FIELD', 'ER_RETURNS', 'Null return date', v_count,
            CASE WHEN v_count = 0 THEN 'PASS' ELSE 'FAIL' END,
            v_count || ' returns with null date');

    -- Log into audit
    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_DATA_QUALITY_RESULTS', 'QUALITY_CHECK', 'BATCH', SYSDATE, 'Data quality check completed');

    COMMIT;

END;
/

-- ============================================================
-- STEP 3: Summary Views
-- ============================================================

-- Overall Summary by Category
CREATE OR REPLACE VIEW VW_DQ_SUMMARY AS
SELECT CHECK_CATEGORY,
       COUNT(*) AS TOTAL_CHECKS,
       SUM(CASE WHEN CHECK_STATUS = 'PASS' THEN 1 ELSE 0 END) AS PASSED,
       SUM(CASE WHEN CHECK_STATUS = 'FAIL' THEN 1 ELSE 0 END) AS FAILED,
       ROUND(SUM(CASE WHEN CHECK_STATUS = 'PASS' THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS PASS_RATE,
       SUM(FAILED_COUNT) AS TOTAL_FAILED_RECORDS,
       MAX(CHECKED_AT) AS LAST_CHECKED
FROM ER_DATA_QUALITY_RESULTS
GROUP BY CHECK_CATEGORY;
/

-- Detailed Failed Checks Only
CREATE OR REPLACE VIEW VW_DQ_FAILED_CHECKS AS
SELECT CHECK_ID,
       CHECK_CATEGORY,
       TABLE_NAME,
       CHECK_NAME,
       FAILED_COUNT,
       REMARKS,
       CHECKED_AT
FROM ER_DATA_QUALITY_RESULTS
WHERE CHECK_STATUS = 'FAIL'
ORDER BY FAILED_COUNT DESC;
/

-- Table Level Summary
CREATE OR REPLACE VIEW VW_DQ_TABLE_SUMMARY AS
SELECT TABLE_NAME,
       COUNT(*) AS TOTAL_CHECKS,
       SUM(CASE WHEN CHECK_STATUS = 'PASS' THEN 1 ELSE 0 END) AS PASSED,
       SUM(CASE WHEN CHECK_STATUS = 'FAIL' THEN 1 ELSE 0 END) AS FAILED,
       ROUND(SUM(CASE WHEN CHECK_STATUS = 'PASS' THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS PASS_RATE,
       SUM(FAILED_COUNT) AS TOTAL_FAILED_RECORDS
FROM ER_DATA_QUALITY_RESULTS
GROUP BY TABLE_NAME;
/

-- Overall Score
CREATE OR REPLACE VIEW VW_DQ_OVERALL_SCORE AS
SELECT COUNT(*) AS TOTAL_CHECKS,
       SUM(CASE WHEN CHECK_STATUS = 'PASS' THEN 1 ELSE 0 END) AS TOTAL_PASSED,
       SUM(CASE WHEN CHECK_STATUS = 'FAIL' THEN 1 ELSE 0 END) AS TOTAL_FAILED,
       ROUND(SUM(CASE WHEN CHECK_STATUS = 'PASS' THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS OVERALL_QUALITY_SCORE,
       SUM(FAILED_COUNT) AS TOTAL_FAILED_RECORDS,
       MAX(CHECKED_AT) AS LAST_RUN
FROM ER_DATA_QUALITY_RESULTS;
/

-- ============================================================
-- RUN AND VIEW RESULTS
-- ============================================================

-- EXEC SP_DATA_QUALITY_CHECK;
-- SELECT * FROM VW_DQ_OVERALL_SCORE;
-- SELECT * FROM VW_DQ_SUMMARY;
-- SELECT * FROM VW_DQ_TABLE_SUMMARY;
-- SELECT * FROM VW_DQ_FAILED_CHECKS;
-- SELECT * FROM ER_DATA_QUALITY_RESULTS ORDER BY CHECK_CATEGORY, TABLE_NAME;
