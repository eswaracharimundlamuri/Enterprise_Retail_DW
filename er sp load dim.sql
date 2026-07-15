CREATE OR REPLACE PROCEDURE SP_LOAD_ER_TO_DIM
AS
    v_count NUMBER;
BEGIN

    -- ============================================================
    -- DIM_CUSTOMER
    -- ============================================================

    -- Insert new
    INSERT INTO DIM_CUSTOMER (CUSTOMER_ID, CUSTOMER_NAME, EMAIL, PHONE, CITY, STATE, COUNTRY, SIGNUP_DATE, TENURE_YEARS, IS_ACTIVE, EFFECTIVE_DATE, EXPIRY_DATE, IS_CURRENT)
    SELECT CUSTOMER_ID,
           CUSTOMER_NAME,
           EMAIL,
           PHONE,
           CITY,
           STATE,
           COUNTRY,
           SIGNUP_DATE,
           FN_CALC_TENURE(SIGNUP_DATE),
           FN_CALC_IS_ACTIVE(CUSTOMER_ID),
           SYSDATE,
           TO_DATE('31-DEC-9999','DD-MON-YYYY'),
           'Y'
    FROM ER_CUSTOMERS e
    WHERE NOT EXISTS (
        SELECT 1 FROM DIM_CUSTOMER d
        WHERE d.CUSTOMER_ID = e.CUSTOMER_ID
        AND d.IS_CURRENT = 'Y'
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('DIM_CUSTOMER', 'DIM_INSERT', 'BATCH', SYSDATE, v_count || ' new customers loaded to DIM');

    -- Refresh tenure and is_active for all current records
    UPDATE DIM_CUSTOMER
    SET TENURE_YEARS = FN_CALC_TENURE(SIGNUP_DATE),
        IS_ACTIVE    = FN_CALC_IS_ACTIVE(CUSTOMER_ID)
    WHERE IS_CURRENT = 'Y';

    -- ============================================================
    -- DIM_PRODUCT
    -- ============================================================

    -- Insert new
    INSERT INTO DIM_PRODUCT (PRODUCT_ID, PRODUCT_NAME, CATEGORY, BRAND, SUPPLIER, COST_PRICE, SELLING_PRICE, STOCK_QUANTITY, MARGIN_PERCENTAGE, STOCK_STATUS)
    SELECT PRODUCT_ID,
           PRODUCT_NAME,
           CATEGORY,
           BRAND,
           SUPPLIER,
           COST_PRICE,
           SELLING_PRICE,
           STOCK_QUANTITY,
           FN_CALC_MARGIN(COST_PRICE, SELLING_PRICE),
           FN_CALC_STOCK_STATUS(STOCK_QUANTITY)
    FROM ER_PRODUCTS e
    WHERE NOT EXISTS (
        SELECT 1 FROM DIM_PRODUCT d
        WHERE d.PRODUCT_ID = e.PRODUCT_ID
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('DIM_PRODUCT', 'DIM_INSERT', 'BATCH', SYSDATE, v_count || ' new products loaded to DIM');

    -- Update existing products
    MERGE INTO DIM_PRODUCT d
    USING ER_PRODUCTS e
    ON (d.PRODUCT_ID = e.PRODUCT_ID)
    WHEN MATCHED THEN
        UPDATE SET
            d.PRODUCT_NAME      = e.PRODUCT_NAME,
            d.CATEGORY          = e.CATEGORY,
            d.BRAND             = e.BRAND,
            d.SUPPLIER          = e.SUPPLIER,
            d.COST_PRICE        = e.COST_PRICE,
            d.SELLING_PRICE     = e.SELLING_PRICE,
            d.STOCK_QUANTITY    = e.STOCK_QUANTITY,
            d.MARGIN_PERCENTAGE = FN_CALC_MARGIN(e.COST_PRICE, e.SELLING_PRICE),
            d.STOCK_STATUS      = FN_CALC_STOCK_STATUS(e.STOCK_QUANTITY);

    -- ============================================================
    -- DIM_STORE
    -- ============================================================

    -- Insert new
    INSERT INTO DIM_STORE (STORE_ID, STORE_NAME, CITY, STATE, MANAGER_NAME, OPENING_DATE, STORE_AGE_YEARS)
    SELECT STORE_ID,
           STORE_NAME,
           CITY,
           STATE,
           MANAGER_NAME,
           OPENING_DATE,
           FN_CALC_STORE_AGE(OPENING_DATE)
    FROM ER_STORES e
    WHERE NOT EXISTS (
        SELECT 1 FROM DIM_STORE d
        WHERE d.STORE_ID = e.STORE_ID
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('DIM_STORE', 'DIM_INSERT', 'BATCH', SYSDATE, v_count || ' new stores loaded to DIM');

    -- Update existing stores
    MERGE INTO DIM_STORE d
    USING ER_STORES e
    ON (d.STORE_ID = e.STORE_ID)
    WHEN MATCHED THEN
        UPDATE SET
            d.STORE_NAME      = e.STORE_NAME,
            d.CITY            = e.CITY,
            d.STATE           = e.STATE,
            d.MANAGER_NAME    = e.MANAGER_NAME,
            d.OPENING_DATE    = e.OPENING_DATE,
            d.STORE_AGE_YEARS = FN_CALC_STORE_AGE(e.OPENING_DATE);

    COMMIT;

END;
/
