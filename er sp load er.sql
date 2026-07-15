CREATE OR REPLACE PROCEDURE SP_LOAD_STG_TO_ER
AS
    v_watermark DATE;
    v_count     NUMBER;
BEGIN

    -- ============================================================
    -- CUSTOMERS: STG to ER
    -- ============================================================

    SELECT LAST_LOAD_AT INTO v_watermark FROM ER_WATERMARK WHERE TABLE_NAME = 'STG_CUSTOMERS';

    -- INSERT new customers
    INSERT INTO ER_CUSTOMERS (CUSTOMER_ID, CUSTOMER_NAME, EMAIL, PHONE, CITY, STATE, COUNTRY, SIGNUP_DATE, UPDATED_AT)
    SELECT TO_NUMBER(CUSTOMER_ID),
           CUSTOMER_NAME,
           EMAIL,
           PHONE,
           CITY,
           STATE,
           COUNTRY,
           TO_DATE(SIGNUP_DATE, 'DD-MON-YYYY'),
           SYSDATE
    FROM STG_CUSTOMERS s
    WHERE s.LOAD_STATUS = 'PROCESSED'
    AND s.LOAD_TIMESTAMP > v_watermark
    AND NOT EXISTS (
        SELECT 1 FROM ER_CUSTOMERS e
        WHERE e.CUSTOMER_ID = TO_NUMBER(s.CUSTOMER_ID)
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_CUSTOMERS', 'INCREMENTAL_INSERT', 'BATCH', SYSDATE, v_count || ' new customers inserted');

    -- UPDATE changed customers
    MERGE INTO ER_CUSTOMERS e
    USING (
        SELECT TO_NUMBER(CUSTOMER_ID) AS CUSTOMER_ID,
               CUSTOMER_NAME, EMAIL, PHONE, CITY, STATE, COUNTRY,
               TO_DATE(SIGNUP_DATE, 'DD-MON-YYYY') AS SIGNUP_DATE
        FROM STG_CUSTOMERS
        WHERE LOAD_STATUS = 'PROCESSED'
        AND LOAD_TIMESTAMP > v_watermark
    ) s
    ON (e.CUSTOMER_ID = s.CUSTOMER_ID)
    WHEN MATCHED THEN
        UPDATE SET
            e.CUSTOMER_NAME = s.CUSTOMER_NAME,
            e.EMAIL         = s.EMAIL,
            e.PHONE         = s.PHONE,
            e.CITY          = s.CITY,
            e.STATE         = s.STATE,
            e.COUNTRY       = s.COUNTRY,
            e.UPDATED_AT    = SYSDATE
        WHERE e.CUSTOMER_NAME != s.CUSTOMER_NAME
           OR NVL(e.EMAIL,'X') != NVL(s.EMAIL,'X')
           OR NVL(e.PHONE,'X') != NVL(s.PHONE,'X')
           OR NVL(e.CITY,'X') != NVL(s.CITY,'X')
           OR NVL(e.STATE,'X') != NVL(s.STATE,'X')
           OR NVL(e.COUNTRY,'X') != NVL(s.COUNTRY,'X');

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_CUSTOMERS', 'INCREMENTAL_UPDATE', 'BATCH', SYSDATE, v_count || ' customers updated');

    -- ============================================================
    -- PRODUCTS: STG to ER
    -- ============================================================

    SELECT LAST_LOAD_AT INTO v_watermark FROM ER_WATERMARK WHERE TABLE_NAME = 'STG_PRODUCTS';

    INSERT INTO ER_PRODUCTS (PRODUCT_ID, PRODUCT_NAME, CATEGORY, BRAND, SUPPLIER, COST_PRICE, SELLING_PRICE, STOCK_QUANTITY, UPDATED_AT)
    SELECT TO_NUMBER(PRODUCT_ID),
           PRODUCT_NAME,
           CATEGORY,
           BRAND,
           SUPPLIER,
           TO_NUMBER(COST_PRICE),
           TO_NUMBER(SELLING_PRICE),
           TO_NUMBER(STOCK_QUANTITY),
           SYSDATE
    FROM STG_PRODUCTS s
    WHERE s.LOAD_STATUS = 'PROCESSED'
    AND s.LOAD_TIMESTAMP > v_watermark
    AND NOT EXISTS (
        SELECT 1 FROM ER_PRODUCTS e
        WHERE e.PRODUCT_ID = TO_NUMBER(s.PRODUCT_ID)
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_PRODUCTS', 'INCREMENTAL_INSERT', 'BATCH', SYSDATE, v_count || ' new products inserted');

    MERGE INTO ER_PRODUCTS e
    USING (
        SELECT TO_NUMBER(PRODUCT_ID) AS PRODUCT_ID,
               PRODUCT_NAME, CATEGORY, BRAND, SUPPLIER,
               TO_NUMBER(COST_PRICE) AS COST_PRICE,
               TO_NUMBER(SELLING_PRICE) AS SELLING_PRICE,
               TO_NUMBER(STOCK_QUANTITY) AS STOCK_QUANTITY
        FROM STG_PRODUCTS
        WHERE LOAD_STATUS = 'PROCESSED'
        AND LOAD_TIMESTAMP > v_watermark
    ) s
    ON (e.PRODUCT_ID = s.PRODUCT_ID)
    WHEN MATCHED THEN
        UPDATE SET
            e.PRODUCT_NAME  = s.PRODUCT_NAME,
            e.CATEGORY      = s.CATEGORY,
            e.BRAND         = s.BRAND,
            e.SUPPLIER      = s.SUPPLIER,
            e.COST_PRICE    = s.COST_PRICE,
            e.SELLING_PRICE = s.SELLING_PRICE,
            e.STOCK_QUANTITY = s.STOCK_QUANTITY,
            e.UPDATED_AT    = SYSDATE
        WHERE e.PRODUCT_NAME != s.PRODUCT_NAME
           OR NVL(e.CATEGORY,'X') != NVL(s.CATEGORY,'X')
           OR e.COST_PRICE != s.COST_PRICE
           OR e.SELLING_PRICE != s.SELLING_PRICE
           OR e.STOCK_QUANTITY != s.STOCK_QUANTITY;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_PRODUCTS', 'INCREMENTAL_UPDATE', 'BATCH', SYSDATE, v_count || ' products updated');

    -- ============================================================
    -- STORES: STG to ER
    -- ============================================================

    SELECT LAST_LOAD_AT INTO v_watermark FROM ER_WATERMARK WHERE TABLE_NAME = 'STG_STORES';

    INSERT INTO ER_STORES (STORE_ID, STORE_NAME, CITY, STATE, MANAGER_NAME, OPENING_DATE, UPDATED_AT)
    SELECT TO_NUMBER(STORE_ID),
           STORE_NAME,
           CITY,
           STATE,
           MANAGER_NAME,
           TO_DATE(OPENING_DATE, 'DD-MON-YYYY'),
           SYSDATE
    FROM STG_STORES s
    WHERE s.LOAD_STATUS = 'PROCESSED'
    AND s.LOAD_TIMESTAMP > v_watermark
    AND NOT EXISTS (
        SELECT 1 FROM ER_STORES e
        WHERE e.STORE_ID = TO_NUMBER(s.STORE_ID)
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_STORES', 'INCREMENTAL_INSERT', 'BATCH', SYSDATE, v_count || ' new stores inserted');

    MERGE INTO ER_STORES e
    USING (
        SELECT TO_NUMBER(STORE_ID) AS STORE_ID,
               STORE_NAME, CITY, STATE, MANAGER_NAME,
               TO_DATE(OPENING_DATE, 'DD-MON-YYYY') AS OPENING_DATE
        FROM STG_STORES
        WHERE LOAD_STATUS = 'PROCESSED'
        AND LOAD_TIMESTAMP > v_watermark
    ) s
    ON (e.STORE_ID = s.STORE_ID)
    WHEN MATCHED THEN
        UPDATE SET
            e.STORE_NAME   = s.STORE_NAME,
            e.CITY         = s.CITY,
            e.STATE        = s.STATE,
            e.MANAGER_NAME = s.MANAGER_NAME,
            e.OPENING_DATE = s.OPENING_DATE,
            e.UPDATED_AT   = SYSDATE
        WHERE e.STORE_NAME != s.STORE_NAME
           OR NVL(e.CITY,'X') != NVL(s.CITY,'X')
           OR NVL(e.STATE,'X') != NVL(s.STATE,'X')
           OR NVL(e.MANAGER_NAME,'X') != NVL(s.MANAGER_NAME,'X');

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_STORES', 'INCREMENTAL_UPDATE', 'BATCH', SYSDATE, v_count || ' stores updated');

    -- ============================================================
    -- ORDERS: STG to ER (INSERT new, UPDATE only order_status)
    -- ============================================================

    SELECT LAST_LOAD_AT INTO v_watermark FROM ER_WATERMARK WHERE TABLE_NAME = 'STG_ORDERS';

    INSERT INTO ER_ORDERS (ORDER_ID, CUSTOMER_ID, PRODUCT_ID, STORE_ID, ORDER_DATE, QUANTITY, UNIT_PRICE, DISCOUNT, PAYMENT_MODE, SHIPPING_ADDRESS, ORDER_STATUS, UPDATED_AT)
    SELECT TO_NUMBER(ORDER_ID),
           TO_NUMBER(CUSTOMER_ID),
           TO_NUMBER(PRODUCT_ID),
           CASE WHEN STORE_ID IS NOT NULL THEN TO_NUMBER(STORE_ID) ELSE NULL END,
           TO_DATE(ORDER_DATE, 'DD-MON-YYYY'),
           TO_NUMBER(QUANTITY),
           TO_NUMBER(UNIT_PRICE),
           TO_NUMBER(DISCOUNT),
           PAYMENT_MODE,
           SHIPPING_ADDRESS,
           ORDER_STATUS,
           SYSDATE
    FROM STG_ORDERS s
    WHERE s.LOAD_STATUS = 'PROCESSED'
    AND s.LOAD_TIMESTAMP > v_watermark
    AND NOT EXISTS (
        SELECT 1 FROM ER_ORDERS e
        WHERE e.ORDER_ID = TO_NUMBER(s.ORDER_ID)
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_ORDERS', 'INCREMENTAL_INSERT', 'BATCH', SYSDATE, v_count || ' new orders inserted');

    -- Update only order_status for existing orders
    MERGE INTO ER_ORDERS e
    USING (
        SELECT TO_NUMBER(ORDER_ID) AS ORDER_ID,
               ORDER_STATUS
        FROM STG_ORDERS
        WHERE LOAD_STATUS = 'PROCESSED'
        AND LOAD_TIMESTAMP > v_watermark
    ) s
    ON (e.ORDER_ID = s.ORDER_ID)
    WHEN MATCHED THEN
        UPDATE SET
            e.ORDER_STATUS = s.ORDER_STATUS,
            e.UPDATED_AT   = SYSDATE
        WHERE e.ORDER_STATUS != s.ORDER_STATUS;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_ORDERS', 'INCREMENTAL_UPDATE', 'BATCH', SYSDATE, v_count || ' order statuses updated');

    -- ============================================================
    -- RETURNS: STG to ER (INSERT only, SKIP existing)
    -- ============================================================

    SELECT LAST_LOAD_AT INTO v_watermark FROM ER_WATERMARK WHERE TABLE_NAME = 'STG_RETURNS';

    INSERT INTO ER_RETURNS (RETURN_ID, ORDER_ID, RETURN_REASON, RETURN_DATE, REFUND_AMOUNT)
    SELECT TO_NUMBER(RETURN_ID),
           TO_NUMBER(ORDER_ID),
           RETURN_REASON,
           TO_DATE(RETURN_DATE, 'DD-MON-YYYY'),
           TO_NUMBER(REFUND_AMOUNT)
    FROM STG_RETURNS s
    WHERE s.LOAD_STATUS = 'PROCESSED'
    AND s.LOAD_TIMESTAMP > v_watermark
    AND NOT EXISTS (
        SELECT 1 FROM ER_RETURNS e
        WHERE e.RETURN_ID = TO_NUMBER(s.RETURN_ID)
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_RETURNS', 'INCREMENTAL_INSERT', 'BATCH', SYSDATE, v_count || ' new returns inserted');

    COMMIT;

END;
/