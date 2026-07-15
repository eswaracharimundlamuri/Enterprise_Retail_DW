CREATE OR REPLACE PROCEDURE SP_CLEAN_NULLS
AS
    v_count NUMBER;
BEGIN

    -- ============================================================
    -- SECTION 1: STG_CUSTOMERS
    -- ============================================================

    -- 1.1 REJECT: Both email bad AND phone bad (no valid contact)
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_CUSTOMERS',
           'ID:' || CUSTOMER_ID || '|NAME:' || NVL(CUSTOMER_NAME,'NULL') || '|EMAIL:' || NVL(EMAIL,'NULL') || '|PHONE:' || NVL(PHONE,'NULL'),
           'No valid contact - email and phone both invalid',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_CUSTOMERS
    WHERE (EMAIL IS NULL OR NOT REGEXP_LIKE(EMAIL, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'))
    AND   (PHONE IS NULL OR NOT REGEXP_LIKE(PHONE, '^[0-9]{10,}$'));

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_CUSTOMERS
    WHERE (EMAIL IS NULL OR NOT REGEXP_LIKE(EMAIL, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'))
    AND   (PHONE IS NULL OR NOT REGEXP_LIKE(PHONE, '^[0-9]{10,}$'));

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - no valid contact');

    -- 1.2 FIX: customer_name from email (replace dot with space, remove numbers)
    UPDATE STG_CUSTOMERS
    SET CUSTOMER_NAME = INITCAP(
        TRIM(
            REGEXP_REPLACE(
                REPLACE(
                    SUBSTR(EMAIL, 1, INSTR(EMAIL, '@') - 1),
                    '.', ' '
                ),
                '[0-9]', ''
            )
        )
    )
    WHERE CUSTOMER_NAME IS NULL
    AND EMAIL IS NOT NULL
    AND REGEXP_LIKE(EMAIL, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'NULL_FIX', 'BATCH', SYSDATE, v_count || ' customer names fixed from email');

    -- 1.3 REJECT: customer_name still null after fix
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_CUSTOMERS',
           'ID:' || CUSTOMER_ID || '|EMAIL:' || NVL(EMAIL,'NULL'),
           'Customer name null and cannot fix from email',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_CUSTOMERS
    WHERE CUSTOMER_NAME IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_CUSTOMERS WHERE CUSTOMER_NAME IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - name still null');

    -- 1.4 REJECT: city null AND state null
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_CUSTOMERS',
           'ID:' || CUSTOMER_ID || '|NAME:' || CUSTOMER_NAME,
           'Both city and state are null',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_CUSTOMERS
    WHERE CITY IS NULL AND STATE IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_CUSTOMERS WHERE CITY IS NULL AND STATE IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - city and state both null');

    -- 1.5 FIX: city from other customers with same state (where city null, state not null)
    UPDATE STG_CUSTOMERS c
    SET CITY = (
        SELECT CITY FROM (
            SELECT CITY, COUNT(*) AS cnt
            FROM STG_CUSTOMERS
            WHERE STATE = c.STATE
            AND CITY IS NOT NULL
            GROUP BY CITY
            ORDER BY cnt DESC
        ) WHERE ROWNUM = 1
    )
    WHERE CITY IS NULL
    AND STATE IS NOT NULL;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'NULL_FIX', 'BATCH', SYSDATE, v_count || ' city values fixed from same state');

    -- 1.6 FIX: state from other customers with same city (most frequent)
    UPDATE STG_CUSTOMERS c
    SET STATE = (
        SELECT STATE FROM (
            SELECT STATE, COUNT(*) AS cnt
            FROM STG_CUSTOMERS
            WHERE CITY = c.CITY
            AND STATE IS NOT NULL
            GROUP BY STATE
            ORDER BY cnt DESC
        ) WHERE ROWNUM = 1
    )
    WHERE STATE IS NULL
    AND CITY IS NOT NULL;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'NULL_FIX', 'BATCH', SYSDATE, v_count || ' state values fixed from same city');

    -- 1.7 REJECT: state still null after fix
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_CUSTOMERS',
           'ID:' || CUSTOMER_ID || '|NAME:' || CUSTOMER_NAME || '|CITY:' || NVL(CITY,'NULL'),
           'State null and cannot fix from city',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_CUSTOMERS
    WHERE STATE IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_CUSTOMERS WHERE STATE IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - state still null');

    -- 1.8 FIX: country from other customers with same city or state
    UPDATE STG_CUSTOMERS c
    SET COUNTRY = (
        SELECT COUNTRY FROM (
            SELECT COUNTRY, COUNT(*) AS cnt
            FROM STG_CUSTOMERS
            WHERE (CITY = c.CITY OR STATE = c.STATE)
            AND COUNTRY IS NOT NULL
            GROUP BY COUNTRY
            ORDER BY cnt DESC
        ) WHERE ROWNUM = 1
    )
    WHERE COUNTRY IS NULL;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'NULL_FIX', 'BATCH', SYSDATE, v_count || ' country values fixed from same city or state');

    -- 1.9 REJECT: country still null after fix
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_CUSTOMERS',
           'ID:' || CUSTOMER_ID || '|NAME:' || CUSTOMER_NAME,
           'Country null and cannot fix',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_CUSTOMERS
    WHERE COUNTRY IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_CUSTOMERS WHERE COUNTRY IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - country still null');

    -- ============================================================
    -- SECTION 2: STG_PRODUCTS
    -- ============================================================

    -- 2.1 REJECT: all four (name, category, brand, supplier) null
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_PRODUCTS',
           'ID:' || PRODUCT_ID,
           'Product name, category, brand and supplier all null',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_PRODUCTS
    WHERE PRODUCT_NAME IS NULL
    AND CATEGORY IS NULL
    AND BRAND IS NULL
    AND SUPPLIER IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_PRODUCTS
    WHERE PRODUCT_NAME IS NULL
    AND CATEGORY IS NULL
    AND BRAND IS NULL
    AND SUPPLIER IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_PRODUCTS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - all fields null');

    -- 2.2 FIX: product_name null to UNKNOWN
    UPDATE STG_PRODUCTS
    SET PRODUCT_NAME = 'UNKNOWN'
    WHERE PRODUCT_NAME IS NULL;

    -- 2.3 FIX: category null to UNKNOWN
    UPDATE STG_PRODUCTS
    SET CATEGORY = 'UNKNOWN'
    WHERE CATEGORY IS NULL;

    -- 2.4 FIX: category INITCAP and singular to plural
    UPDATE STG_PRODUCTS
    SET CATEGORY = INITCAP(CATEGORY);

    UPDATE STG_PRODUCTS
    SET CATEGORY = 'Electronics'
    WHERE CATEGORY IN ('Electronic', 'Electronc');

    UPDATE STG_PRODUCTS
    SET CATEGORY = 'Accessories'
    WHERE CATEGORY IN ('Accessory', 'Accessorie');

    -- 2.5 FIX: brand null - get from product with same first word
    UPDATE STG_PRODUCTS p
    SET BRAND = (
        SELECT BRAND FROM (
            SELECT BRAND
            FROM STG_PRODUCTS
            WHERE SUBSTR(PRODUCT_NAME, 1, INSTR(PRODUCT_NAME || ' ', ' ') - 1)
                = SUBSTR(p.PRODUCT_NAME, 1, INSTR(p.PRODUCT_NAME || ' ', ' ') - 1)
            AND BRAND IS NOT NULL
            AND ROWID != p.ROWID
            ORDER BY ROWID
        ) WHERE ROWNUM = 1
    )
    WHERE BRAND IS NULL
    AND PRODUCT_NAME != 'UNKNOWN';

    UPDATE STG_PRODUCTS
    SET BRAND = 'UNKNOWN'
    WHERE BRAND IS NULL;

    -- 2.6 FIX: supplier null - get from product with same first word
    UPDATE STG_PRODUCTS p
    SET SUPPLIER = (
        SELECT SUPPLIER FROM (
            SELECT SUPPLIER
            FROM STG_PRODUCTS
            WHERE SUBSTR(PRODUCT_NAME, 1, INSTR(PRODUCT_NAME || ' ', ' ') - 1)
                = SUBSTR(p.PRODUCT_NAME, 1, INSTR(p.PRODUCT_NAME || ' ', ' ') - 1)
            AND SUPPLIER IS NOT NULL
            AND ROWID != p.ROWID
            ORDER BY ROWID
        ) WHERE ROWNUM = 1
    )
    WHERE SUPPLIER IS NULL
    AND PRODUCT_NAME != 'UNKNOWN';

    UPDATE STG_PRODUCTS
    SET SUPPLIER = 'UNKNOWN'
    WHERE SUPPLIER IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_PRODUCTS', 'NULL_FIX', 'BATCH', SYSDATE, 'Product null values fixed');

    -- ============================================================
    -- SECTION 3: STG_STORES
    -- ============================================================

    -- 3.1 FIX: city null to UNKNOWN
    UPDATE STG_STORES
    SET CITY = 'UNKNOWN'
    WHERE CITY IS NULL;

    -- 3.2 FIX: state from other stores with same city
    UPDATE STG_STORES s
    SET STATE = (
        SELECT STATE FROM (
            SELECT STATE, COUNT(*) AS cnt
            FROM STG_STORES
            WHERE CITY = s.CITY
            AND STATE IS NOT NULL
            GROUP BY STATE
            ORDER BY cnt DESC
        ) WHERE ROWNUM = 1
    )
    WHERE STATE IS NULL
    AND CITY != 'UNKNOWN';

    -- 3.3 FIX: state to UPPER
    UPDATE STG_STORES
    SET STATE = UPPER(STATE)
    WHERE STATE IS NOT NULL;

    -- 3.4 FIX: manager_name null to UNKNOWN
    UPDATE STG_STORES
    SET MANAGER_NAME = 'UNKNOWN'
    WHERE MANAGER_NAME IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_STORES', 'NULL_FIX', 'BATCH', SYSDATE, 'Store null values fixed');

    -- ============================================================
    -- SECTION 4: STG_ORDERS
    -- ============================================================

    -- 4.1 REJECT: store_id, product_id AND customer_id all null
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_ORDERS',
           'ID:' || ORDER_ID,
           'Customer ID, Product ID and Store ID all null',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_ORDERS
    WHERE CUSTOMER_ID IS NULL
    AND PRODUCT_ID IS NULL
    AND STORE_ID IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_ORDERS
    WHERE CUSTOMER_ID IS NULL
    AND PRODUCT_ID IS NULL
    AND STORE_ID IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - all IDs null');

    -- 4.2 REJECT: quantity null
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_ORDERS',
           'ID:' || ORDER_ID || '|QTY:NULL',
           'Quantity is null',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_ORDERS
    WHERE QUANTITY IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_ORDERS WHERE QUANTITY IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - quantity null');

    -- 4.3 FIX: customer_id from same shipping_address in another order
    UPDATE STG_ORDERS o
    SET CUSTOMER_ID = (
        SELECT CUSTOMER_ID FROM (
            SELECT CUSTOMER_ID
            FROM STG_ORDERS
            WHERE SHIPPING_ADDRESS = o.SHIPPING_ADDRESS
            AND CUSTOMER_ID IS NOT NULL
            AND ROWID != o.ROWID
            ORDER BY ROWID
        ) WHERE ROWNUM = 1
    )
    WHERE CUSTOMER_ID IS NULL
    AND SHIPPING_ADDRESS IS NOT NULL;

    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_ORDERS',
           'ID:' || ORDER_ID || '|CUST_ID:NULL',
           'Customer ID null after fix attempt',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_ORDERS
    WHERE CUSTOMER_ID IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_ORDERS WHERE CUSTOMER_ID IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - customer ID still null after fix');

    -- 4.4a FIX: product_id to reject
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_ORDERS',
           'ID:' || ORDER_ID || '|PROD_ID:NULL',
           'Product ID is null',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_ORDERS
    WHERE PRODUCT_ID IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_ORDERS WHERE PRODUCT_ID IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - product ID null');
    -- 4. 4b FIX: store_id null to reject
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_ORDERS',
           'ID:' || ORDER_ID || '|STORE_ID:NULL',
           'Store ID is null',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_ORDERS
    WHERE STORE_ID IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_ORDERS WHERE STORE_ID IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - store ID null');

    -- 4.5 FIX: discount null to default 0
    UPDATE STG_ORDERS
    SET DISCOUNT = '0'
    WHERE DISCOUNT IS NULL;

    -- 4.6 FIX: shipping_address from same customer_id in another order
    UPDATE STG_ORDERS o
    SET SHIPPING_ADDRESS = (
        SELECT SHIPPING_ADDRESS FROM (
            SELECT SHIPPING_ADDRESS
            FROM STG_ORDERS
            WHERE CUSTOMER_ID = o.CUSTOMER_ID
            AND SHIPPING_ADDRESS IS NOT NULL
            AND ROWID != o.ROWID
            ORDER BY ROWID
        ) WHERE ROWNUM = 1
    )
    WHERE SHIPPING_ADDRESS IS NULL
    AND CUSTOMER_ID IS NOT NULL;

    -- 4.7 FIX: unit_price from same product in another order
    UPDATE STG_ORDERS o
    SET UNIT_PRICE = (
        SELECT UNIT_PRICE FROM (
            SELECT UNIT_PRICE
            FROM STG_ORDERS
            WHERE PRODUCT_ID = o.PRODUCT_ID
            AND UNIT_PRICE IS NOT NULL
            AND ROWID != o.ROWID
            ORDER BY ROWID
        ) WHERE ROWNUM = 1
    )
    WHERE UNIT_PRICE IS NULL;

    -- REJECT: unit_price still null
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_ORDERS',
           'ID:' || ORDER_ID || '|PROD:' || NVL(PRODUCT_ID,'NULL'),
           'Unit price null and cannot fix',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_ORDERS
    WHERE UNIT_PRICE IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_ORDERS WHERE UNIT_PRICE IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - unit price still null');

    -- 4.8 FIX: payment_mode from same customer in another order
    UPDATE STG_ORDERS o
    SET PAYMENT_MODE = (
        SELECT PAYMENT_MODE FROM (
            SELECT PAYMENT_MODE
            FROM STG_ORDERS
            WHERE CUSTOMER_ID = o.CUSTOMER_ID
            AND PAYMENT_MODE IS NOT NULL
            AND ROWID != o.ROWID
            ORDER BY ROWID
        ) WHERE ROWNUM = 1
    )
    WHERE PAYMENT_MODE IS NULL;

    UPDATE STG_ORDERS
    SET PAYMENT_MODE = 'UNKNOWN'
    WHERE PAYMENT_MODE IS NULL;

    -- 4.9 FIX: order_status null to UNKNOWN
    UPDATE STG_ORDERS
    SET ORDER_STATUS = 'UNKNOWN'
    WHERE ORDER_STATUS IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'NULL_FIX', 'BATCH', SYSDATE, 'Order null values fixed');

    -- ============================================================
    -- SECTION 5: STG_RETURNS
    -- ============================================================

   -- 5.1 REJECT: order_id null
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_RETURNS',
           'ID:' || RETURN_ID || '|ORDER_ID:NULL',
           'Order ID is null',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_RETURNS
    WHERE ORDER_ID IS NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_RETURNS WHERE ORDER_ID IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_RETURNS', 'NULL_REJECT', 'BATCH', SYSDATE, v_count || ' records rejected - order ID null');

    -- 5.2 FIX: return_reason null to UNKNOWN
    UPDATE STG_RETURNS
    SET RETURN_REASON = 'UNKNOWN'
    WHERE RETURN_REASON IS NULL;

    -- 5.3 FIX: return_date from order's updated_at + 1 day
    UPDATE STG_RETURNS r
    SET RETURN_DATE = (
        SELECT TO_CHAR(TO_DATE(UPDATED_AT, 'DD-MON-YYYY') + 1, 'DD-MON-YYYY')
        FROM STG_ORDERS
        WHERE ORDER_ID = r.ORDER_ID
        AND ROWNUM = 1
    )
    WHERE RETURN_DATE IS NULL
    AND ORDER_ID != '0';

    -- 5.4 FIX: refund_amount null to 0
    UPDATE STG_RETURNS
    SET REFUND_AMOUNT = '0'
    WHERE REFUND_AMOUNT IS NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_RETURNS', 'NULL_FIX', 'BATCH', SYSDATE, 'Return null values fixed');

    COMMIT;

END;
/


