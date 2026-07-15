 CREATE OR REPLACE PROCEDURE SP_STANDARDIZE_DATA
AS
    v_count NUMBER;
BEGIN

    -- ============================================================
    -- SECTION 1: STG_CUSTOMERS
    -- ============================================================

    UPDATE STG_CUSTOMERS
    SET CUSTOMER_NAME = INITCAP(TRIM(CUSTOMER_NAME)),
        EMAIL         = LOWER(TRIM(EMAIL)),
        PHONE         = TRIM(PHONE),
        CITY          = INITCAP(TRIM(CITY)),
        STATE         = UPPER(TRIM(STATE)),
        COUNTRY       = UPPER(TRIM(COUNTRY)),
        SIGNUP_DATE   = TRIM(SIGNUP_DATE),
        UPDATED_AT    = TRIM(UPDATED_AT);

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'STANDARDIZE', 'BATCH', SYSDATE, v_count || ' customer records standardized');

    -- ============================================================
    -- SECTION 2: STG_PRODUCTS
    -- ============================================================

    UPDATE STG_PRODUCTS
    SET PRODUCT_NAME  = INITCAP(TRIM(PRODUCT_NAME)),
        CATEGORY      = UPPER(TRIM(CATEGORY)),
        BRAND         = UPPER(TRIM(BRAND)),
        SUPPLIER      = TRIM(SUPPLIER),
        COST_PRICE    = TRIM(COST_PRICE),
        SELLING_PRICE = TRIM(SELLING_PRICE),
        STOCK_QUANTITY = TRIM(STOCK_QUANTITY),
        UPDATED_AT    = TRIM(UPDATED_AT);

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_PRODUCTS', 'STANDARDIZE', 'BATCH', SYSDATE, v_count || ' product records standardized');

    -- ============================================================
    -- SECTION 3: STG_STORES
    -- ============================================================

    UPDATE STG_STORES
    SET STORE_NAME    = INITCAP(TRIM(STORE_NAME)),
        CITY          = INITCAP(TRIM(CITY)),
        STATE         = UPPER(TRIM(STATE)),
        MANAGER_NAME  = INITCAP(TRIM(MANAGER_NAME)),
        OPENING_DATE  = TRIM(OPENING_DATE),
        UPDATED_AT    = TRIM(UPDATED_AT);

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_STORES', 'STANDARDIZE', 'BATCH', SYSDATE, v_count || ' store records standardized');

    -- ============================================================
    -- SECTION 4: STG_ORDERS
    -- ============================================================

    UPDATE STG_ORDERS
    SET CUSTOMER_ID       = TRIM(CUSTOMER_ID),
        PRODUCT_ID        = TRIM(PRODUCT_ID),
        STORE_ID          = TRIM(STORE_ID),
        ORDER_DATE        = TRIM(ORDER_DATE),
        QUANTITY          = TRIM(QUANTITY),
        UNIT_PRICE        = TRIM(UNIT_PRICE),
        DISCOUNT          = TRIM(DISCOUNT),
        PAYMENT_MODE      = UPPER(TRIM(PAYMENT_MODE)),
        SHIPPING_ADDRESS  = TRIM(SHIPPING_ADDRESS),
        ORDER_STATUS      = UPPER(TRIM(ORDER_STATUS)),
        UPDATED_AT        = TRIM(UPDATED_AT);

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'STANDARDIZE', 'BATCH', SYSDATE, v_count || ' order records standardized');

    -- ============================================================
    -- SECTION 5: STG_RETURNS
    -- ============================================================

    UPDATE STG_RETURNS
    SET ORDER_ID       = TRIM(ORDER_ID),
        RETURN_REASON  = TRIM(RETURN_REASON),
        RETURN_DATE    = TRIM(RETURN_DATE),
        REFUND_AMOUNT  = TRIM(REFUND_AMOUNT);

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_RETURNS', 'STANDARDIZE', 'BATCH', SYSDATE, v_count || ' return records standardized');
    
    UPDATE STG_CUSTOMERS SET LOAD_STATUS = 'PROCESSED' WHERE LOAD_STATUS = 'PENDING';
    UPDATE STG_PRODUCTS SET LOAD_STATUS = 'PROCESSED' WHERE LOAD_STATUS = 'PENDING';
    UPDATE STG_STORES SET LOAD_STATUS = 'PROCESSED' WHERE LOAD_STATUS = 'PENDING';
    UPDATE STG_ORDERS SET LOAD_STATUS = 'PROCESSED' WHERE LOAD_STATUS = 'PENDING';
    UPDATE STG_RETURNS SET LOAD_STATUS = 'PROCESSED' WHERE LOAD_STATUS = 'PENDING';

    COMMIT;

END;
/
