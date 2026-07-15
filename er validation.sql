CREATE OR REPLACE PROCEDURE SP_VALIDATE_DATA
AS
    v_count       NUMBER;
    v_freq_date   VARCHAR2(50);
BEGIN

    -- ============================================================
    -- SECTION 1: STG_CUSTOMERS (6 validations)
    -- ============================================================

    -- V1 & V2: Invalid email AND invalid phone — reject (safety net)
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_CUSTOMERS',
           'ID:' || CUSTOMER_ID || '|EMAIL:' || NVL(EMAIL,'NULL') || '|PHONE:' || NVL(PHONE,'NULL'),
           'Both email and phone invalid',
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
    VALUES ('STG_CUSTOMERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' records rejected - both email and phone invalid');

    -- V3 & V4: Future signup date and date older than 2000 — fix to most frequent valid date
    SELECT SIGNUP_DATE INTO v_freq_date
    FROM (
        SELECT SIGNUP_DATE, COUNT(*) AS cnt
        FROM STG_CUSTOMERS
        WHERE TO_DATE(SIGNUP_DATE, 'DD-MON-YYYY') <= SYSDATE
        AND TO_DATE(SIGNUP_DATE, 'DD-MON-YYYY') >= TO_DATE('01-JAN-2000', 'DD-MON-YYYY')
        GROUP BY SIGNUP_DATE
        ORDER BY cnt DESC
    )
    WHERE ROWNUM = 1;

    UPDATE STG_CUSTOMERS
    SET SIGNUP_DATE = v_freq_date
    WHERE TO_DATE(SIGNUP_DATE, 'DD-MON-YYYY') > SYSDATE;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' future signup dates fixed to most frequent');

    UPDATE STG_CUSTOMERS
    SET SIGNUP_DATE = v_freq_date
    WHERE TO_DATE(SIGNUP_DATE, 'DD-MON-YYYY') < TO_DATE('01-JAN-2000', 'DD-MON-YYYY');

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' old signup dates fixed to most frequent');

    -- V5: Email duplicates — keep old, latest set email NULL if phone valid, otherwise reject
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_CUSTOMERS',
           'ID:' || CUSTOMER_ID || '|EMAIL:' || EMAIL || '|PHONE:' || NVL(PHONE,'NULL'),
           'Duplicate email - latest record with invalid phone',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM (
        SELECT CUSTOMER_ID, EMAIL, PHONE, LOAD_TIMESTAMP,
               ROW_NUMBER() OVER (PARTITION BY EMAIL ORDER BY ROWID DESC) AS rn
        FROM STG_CUSTOMERS
        WHERE EMAIL IN (
            SELECT EMAIL FROM STG_CUSTOMERS
            WHERE EMAIL IS NOT NULL
            GROUP BY EMAIL
            HAVING COUNT(DISTINCT CUSTOMER_ID) > 1
        )
    )
    WHERE rn = 1
    AND (PHONE IS NULL OR NOT REGEXP_LIKE(PHONE, '^[0-9]{10,}$'));

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_CUSTOMERS
    WHERE ROWID IN (
        SELECT rid FROM (
            SELECT ROWID AS rid, EMAIL, PHONE,
                   ROW_NUMBER() OVER (PARTITION BY EMAIL ORDER BY ROWID DESC) AS rn
            FROM STG_CUSTOMERS
            WHERE EMAIL IN (
                SELECT EMAIL FROM STG_CUSTOMERS
                WHERE EMAIL IS NOT NULL
                GROUP BY EMAIL
                HAVING COUNT(DISTINCT CUSTOMER_ID) > 1
            )
        )
        WHERE rn = 1
        AND (PHONE IS NULL OR NOT REGEXP_LIKE(PHONE, '^[0-9]{10,}$'))
    );

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' duplicate email records rejected - invalid phone');

    -- Latest with valid phone: set email to NULL
    UPDATE STG_CUSTOMERS
    SET EMAIL = NULL
    WHERE ROWID IN (
        SELECT rid FROM (
            SELECT ROWID AS rid, EMAIL,
                   ROW_NUMBER() OVER (PARTITION BY EMAIL ORDER BY ROWID DESC) AS rn
            FROM STG_CUSTOMERS
            WHERE EMAIL IN (
                SELECT EMAIL FROM STG_CUSTOMERS
                WHERE EMAIL IS NOT NULL
                GROUP BY EMAIL
                HAVING COUNT(DISTINCT CUSTOMER_ID) > 1
            )
        )
        WHERE rn = 1
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' duplicate email set to NULL for latest records');

    -- V6: Remove special characters and numbers from customer name
    UPDATE STG_CUSTOMERS
    SET CUSTOMER_NAME = INITCAP(TRIM(REGEXP_REPLACE(CUSTOMER_NAME, '[^A-Za-z ]', '')))
    WHERE REGEXP_LIKE(CUSTOMER_NAME, '[^A-Za-z ]');

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_CUSTOMERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' customer names cleaned of special chars and numbers');

    -- ============================================================
    -- SECTION 2: STG_PRODUCTS (6 validations)
    -- ============================================================

    -- V9: Negative cost price — make positive
    UPDATE STG_PRODUCTS
    SET COST_PRICE = TO_CHAR(ABS(TO_NUMBER(COST_PRICE)))
    WHERE TO_NUMBER(COST_PRICE) < 0;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_PRODUCTS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' negative cost prices made positive');

    -- V10: Negative selling price — make positive
    UPDATE STG_PRODUCTS
    SET SELLING_PRICE = TO_CHAR(ABS(TO_NUMBER(SELLING_PRICE)))
    WHERE TO_NUMBER(SELLING_PRICE) < 0;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_PRODUCTS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' negative selling prices made positive');

    -- V11: Selling price < cost price — interchange
    UPDATE STG_PRODUCTS
    SET SELLING_PRICE = COST_PRICE,
        COST_PRICE = SELLING_PRICE
    WHERE TO_NUMBER(SELLING_PRICE) < TO_NUMBER(COST_PRICE);

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_PRODUCTS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' selling and cost prices interchanged');

    -- V12: Selling price is zero — set to cost_price + 30%
    UPDATE STG_PRODUCTS
    SET SELLING_PRICE = TO_CHAR(ROUND(TO_NUMBER(COST_PRICE) * 1.3, 2))
    WHERE TO_NUMBER(SELLING_PRICE) = 0;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_PRODUCTS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' zero selling prices set to cost + 30%');

    -- V13: Negative stock quantity — make positive
    UPDATE STG_PRODUCTS
    SET STOCK_QUANTITY = TO_CHAR(ABS(TO_NUMBER(STOCK_QUANTITY)))
    WHERE TO_NUMBER(STOCK_QUANTITY) < 0;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_PRODUCTS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' negative stock quantities made positive');

    -- V14: Duplicate product name different ID — if cost, quantity, date all same reject latest
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_PRODUCTS',
           'ID:' || PRODUCT_ID || '|NAME:' || PRODUCT_NAME,
           'Duplicate product name with same cost, quantity and date',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM (
        SELECT PRODUCT_ID, PRODUCT_NAME, COST_PRICE, STOCK_QUANTITY, UPDATED_AT, LOAD_TIMESTAMP,
               ROW_NUMBER() OVER (PARTITION BY PRODUCT_NAME, COST_PRICE, STOCK_QUANTITY, UPDATED_AT ORDER BY ROWID) AS rn
        FROM STG_PRODUCTS
        WHERE PRODUCT_NAME IN (
            SELECT PRODUCT_NAME FROM STG_PRODUCTS
            GROUP BY PRODUCT_NAME
            HAVING COUNT(DISTINCT PRODUCT_ID) > 1
        )
    )
    WHERE rn > 1;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_PRODUCTS
    WHERE ROWID IN (
        SELECT rid FROM (
            SELECT ROWID AS rid, PRODUCT_NAME, COST_PRICE, STOCK_QUANTITY, UPDATED_AT,
                   ROW_NUMBER() OVER (PARTITION BY PRODUCT_NAME, COST_PRICE, STOCK_QUANTITY, UPDATED_AT ORDER BY ROWID) AS rn
            FROM STG_PRODUCTS
            WHERE PRODUCT_NAME IN (
                SELECT PRODUCT_NAME FROM STG_PRODUCTS
                GROUP BY PRODUCT_NAME
                HAVING COUNT(DISTINCT PRODUCT_ID) > 1
            )
        )
        WHERE rn > 1
    );

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_PRODUCTS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' duplicate product name records rejected');

    -- ============================================================
    -- SECTION 3: STG_STORES (3 validations)
    -- ============================================================

    -- V15: Future opening date — set most frequent valid date
    SELECT OPENING_DATE INTO v_freq_date
    FROM (
        SELECT OPENING_DATE, COUNT(*) AS cnt
        FROM STG_STORES
        WHERE TO_DATE(OPENING_DATE, 'DD-MON-YYYY') <= SYSDATE
        AND TO_DATE(OPENING_DATE, 'DD-MON-YYYY') >= TO_DATE('01-JAN-2000', 'DD-MON-YYYY')
        GROUP BY OPENING_DATE
        ORDER BY cnt DESC
    )
    WHERE ROWNUM = 1;

    UPDATE STG_STORES
    SET OPENING_DATE = v_freq_date
    WHERE TO_DATE(OPENING_DATE, 'DD-MON-YYYY') > SYSDATE;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_STORES', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' future opening dates fixed to most frequent');

    -- V16: Opening date older than 2000 — set most frequent valid date
    UPDATE STG_STORES
    SET OPENING_DATE = v_freq_date
    WHERE TO_DATE(OPENING_DATE, 'DD-MON-YYYY') < TO_DATE('01-JAN-2000', 'DD-MON-YYYY');

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_STORES', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' old opening dates fixed to most frequent');

    -- V17: Duplicate store name different ID — if city, manager, date all same reject latest
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_STORES',
           'ID:' || STORE_ID || '|NAME:' || STORE_NAME,
           'Duplicate store name with same city, manager and date',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM (
        SELECT STORE_ID, STORE_NAME, CITY, MANAGER_NAME, OPENING_DATE, LOAD_TIMESTAMP,
               ROW_NUMBER() OVER (PARTITION BY STORE_NAME, CITY, MANAGER_NAME, OPENING_DATE ORDER BY ROWID DESC) AS rn
        FROM STG_STORES
        WHERE STORE_NAME IN (
            SELECT STORE_NAME FROM STG_STORES
            GROUP BY STORE_NAME
            HAVING COUNT(DISTINCT STORE_ID) > 1
        )
    )
    WHERE rn = 1;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_STORES
    WHERE ROWID IN (
        SELECT rid FROM (
            SELECT ROWID AS rid, STORE_NAME, CITY, MANAGER_NAME, OPENING_DATE,
                   ROW_NUMBER() OVER (PARTITION BY STORE_NAME, CITY, MANAGER_NAME, OPENING_DATE ORDER BY ROWID DESC) AS rn
            FROM STG_STORES
            WHERE STORE_NAME IN (
                SELECT STORE_NAME FROM STG_STORES
                GROUP BY STORE_NAME
                HAVING COUNT(DISTINCT STORE_ID) > 1
            )
        )
        WHERE rn = 1
    );

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_STORES', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' duplicate store name records rejected');

    -- ============================================================
    -- SECTION 4: STG_ORDERS (10 validations)
    -- ============================================================

    -- V19: Negative quantity — make positive
    UPDATE STG_ORDERS
    SET QUANTITY = TO_CHAR(ABS(TO_NUMBER(QUANTITY)))
    WHERE TO_NUMBER(QUANTITY) < 0;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' negative quantities made positive');

    -- V20: Negative unit price — make positive
    UPDATE STG_ORDERS
    SET UNIT_PRICE = TO_CHAR(ABS(TO_NUMBER(UNIT_PRICE)))
    WHERE TO_NUMBER(UNIT_PRICE) < 0;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' negative unit prices made positive');

    -- V21: Invalid discount — make positive, if more than 2 digits keep first 2
    UPDATE STG_ORDERS
    SET DISCOUNT = TO_CHAR(
        CASE
            WHEN ABS(TO_NUMBER(DISCOUNT)) > 99
            THEN TO_NUMBER(SUBSTR(TO_CHAR(ABS(TO_NUMBER(DISCOUNT))), 1, 2))
            ELSE ABS(TO_NUMBER(DISCOUNT))
        END
    )
    WHERE TO_NUMBER(DISCOUNT) < 0 OR TO_NUMBER(DISCOUNT) > 100;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' invalid discounts fixed');

    -- V22: Invalid payment method — set UNKNOWN
    UPDATE STG_ORDERS
    SET PAYMENT_MODE = 'UNKNOWN'
    WHERE PAYMENT_MODE NOT IN ('Credit Card','Debit Card','UPI','Cash','Net Banking');

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' invalid payment methods set to UNKNOWN');

    -- V23: FK customer_id not found — reject
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_ORDERS',
           'ID:' || ORDER_ID || '|CUST_ID:' || CUSTOMER_ID,
           'Customer ID not found in customers',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_ORDERS
    WHERE CUSTOMER_ID NOT IN (SELECT CUSTOMER_ID FROM STG_CUSTOMERS WHERE CUSTOMER_ID IS NOT NULL)
    AND CUSTOMER_ID IS NOT NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_ORDERS
    WHERE CUSTOMER_ID NOT IN (SELECT CUSTOMER_ID FROM STG_CUSTOMERS WHERE CUSTOMER_ID IS NOT NULL)
    AND CUSTOMER_ID IS NOT NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' records rejected - customer ID not found');

    -- V24: FK product_id not found — reject
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_ORDERS',
           'ID:' || ORDER_ID || '|PROD_ID:' || PRODUCT_ID,
           'Product ID not found in products',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_ORDERS
    WHERE PRODUCT_ID NOT IN (SELECT PRODUCT_ID FROM STG_PRODUCTS WHERE PRODUCT_ID IS NOT NULL)
    AND PRODUCT_ID IS NOT NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_ORDERS
    WHERE PRODUCT_ID NOT IN (SELECT PRODUCT_ID FROM STG_PRODUCTS WHERE PRODUCT_ID IS NOT NULL)
    AND PRODUCT_ID IS NOT NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' records rejected - product ID not found');

    -- V25: FK store_id not found — set NULL
    UPDATE STG_ORDERS
    SET STORE_ID = NULL
    WHERE STORE_ID NOT IN (SELECT STORE_ID FROM STG_STORES WHERE STORE_ID IS NOT NULL)
    AND STORE_ID IS NOT NULL;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' invalid store IDs set to NULL');

    -- V18: Future order date — complex fix
    UPDATE STG_ORDERS o
    SET ORDER_DATE = COALESCE(
        -- Try 1: same customer another order valid date
        (SELECT ORDER_DATE FROM (
            SELECT ORDER_DATE FROM STG_ORDERS
            WHERE CUSTOMER_ID = o.CUSTOMER_ID
            AND TO_DATE(ORDER_DATE, 'DD-MON-YYYY') <= SYSDATE
            AND ROWID != o.ROWID
            ORDER BY ROWID
        ) WHERE ROWNUM = 1),
        -- Try 2: same product another order valid date
        (SELECT ORDER_DATE FROM (
            SELECT ORDER_DATE FROM STG_ORDERS
            WHERE PRODUCT_ID = o.PRODUCT_ID
            AND TO_DATE(ORDER_DATE, 'DD-MON-YYYY') <= SYSDATE
            AND ROWID != o.ROWID
            ORDER BY ROWID
        ) WHERE ROWNUM = 1),
        -- Try 3: order in return table, return_date - 2 days
        (SELECT TO_CHAR(TO_DATE(RETURN_DATE, 'DD-MON-YYYY') - 2, 'DD-MON-YYYY')
         FROM STG_RETURNS
         WHERE ORDER_ID = o.ORDER_ID
         AND TO_DATE(RETURN_DATE, 'DD-MON-YYYY') <= SYSDATE
         AND ROWNUM = 1),
        -- Try 4: most frequent valid order date
        (SELECT ORDER_DATE FROM (
            SELECT ORDER_DATE, COUNT(*) AS cnt
            FROM STG_ORDERS
            WHERE TO_DATE(ORDER_DATE, 'DD-MON-YYYY') <= SYSDATE
            GROUP BY ORDER_DATE
            ORDER BY cnt DESC
        ) WHERE ROWNUM = 1)
    )
    WHERE TO_DATE(ORDER_DATE, 'DD-MON-YYYY') > SYSDATE;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' future order dates fixed');

    -- V26: Order date before customer signup date
    UPDATE STG_ORDERS o
    SET ORDER_DATE = CASE
        WHEN EXISTS (
            SELECT 1 FROM STG_RETURNS r
            WHERE r.ORDER_ID = o.ORDER_ID
            AND TO_DATE(r.RETURN_DATE, 'DD-MON-YYYY') >= (
                SELECT TO_DATE(c.SIGNUP_DATE, 'DD-MON-YYYY')
                FROM STG_CUSTOMERS c
                WHERE c.CUSTOMER_ID = o.CUSTOMER_ID
            )
        )
        THEN (SELECT r.RETURN_DATE FROM STG_RETURNS r WHERE r.ORDER_ID = o.ORDER_ID AND ROWNUM = 1)
        ELSE (SELECT c.SIGNUP_DATE FROM STG_CUSTOMERS c WHERE c.CUSTOMER_ID = o.CUSTOMER_ID)
    END
    WHERE o.CUSTOMER_ID IN (SELECT CUSTOMER_ID FROM STG_CUSTOMERS)
    AND TO_DATE(o.ORDER_DATE, 'DD-MON-YYYY') < (
        SELECT TO_DATE(c.SIGNUP_DATE, 'DD-MON-YYYY')
        FROM STG_CUSTOMERS c
        WHERE c.CUSTOMER_ID = o.CUSTOMER_ID
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' order dates before signup date fixed');

    -- V27: Order date before store opening date
    UPDATE STG_ORDERS o
    SET ORDER_DATE = CASE
        WHEN EXISTS (
            SELECT 1 FROM STG_RETURNS r
            WHERE r.ORDER_ID = o.ORDER_ID
            AND TO_DATE(r.RETURN_DATE, 'DD-MON-YYYY') >= (
                SELECT TO_DATE(s.OPENING_DATE, 'DD-MON-YYYY')
                FROM STG_STORES s
                WHERE s.STORE_ID = o.STORE_ID
            )
        )
        THEN (SELECT r.RETURN_DATE FROM STG_RETURNS r WHERE r.ORDER_ID = o.ORDER_ID AND ROWNUM = 1)
        ELSE (SELECT s.OPENING_DATE FROM STG_STORES s WHERE s.STORE_ID = o.STORE_ID)
    END
    WHERE o.STORE_ID IN (SELECT STORE_ID FROM STG_STORES)
    AND TO_DATE(o.ORDER_DATE, 'DD-MON-YYYY') < (
        SELECT TO_DATE(s.OPENING_DATE, 'DD-MON-YYYY')
        FROM STG_STORES s
        WHERE s.STORE_ID = o.STORE_ID
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' order dates before store opening date fixed');

    -- ============================================================
    -- SECTION 5: STG_RETURNS (6 validations)
    -- ============================================================

    -- V30: FK order_id not found — reject
    INSERT INTO ER_REJECTED_RECORDS (SOURCE_TABLE, RECORD_DATA, REJECTION_REASON, REJECTED_AT, LOAD_TIMESTAMP)
    SELECT 'STG_RETURNS',
           'ID:' || RETURN_ID || '|ORDER_ID:' || ORDER_ID,
           'Order ID not found in orders',
           SYSDATE,
           LOAD_TIMESTAMP
    FROM STG_RETURNS
    WHERE ORDER_ID NOT IN (SELECT ORDER_ID FROM STG_ORDERS WHERE ORDER_ID IS NOT NULL)
    AND ORDER_ID IS NOT NULL;

    v_count := SQL%ROWCOUNT;

    DELETE FROM STG_RETURNS
    WHERE ORDER_ID NOT IN (SELECT ORDER_ID FROM STG_ORDERS WHERE ORDER_ID IS NOT NULL)
    AND ORDER_ID IS NOT NULL;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_RETURNS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' records rejected - order ID not found');
    
 

    -- V29: Negative refund amount — make positive, if greater than selling price set selling price
    UPDATE STG_RETURNS
    SET REFUND_AMOUNT = TO_CHAR(ABS(TO_NUMBER(REFUND_AMOUNT)))
    WHERE TO_NUMBER(REFUND_AMOUNT) < 0;

    UPDATE STG_RETURNS r
    SET REFUND_AMOUNT = (
        SELECT SELLING_PRICE FROM STG_PRODUCTS p
        WHERE p.PRODUCT_ID = (
            SELECT PRODUCT_ID FROM STG_ORDERS o
            WHERE o.ORDER_ID = r.ORDER_ID
            AND ROWNUM = 1
        )
    )
    WHERE ORDER_ID IS NOT NULL
    AND TO_NUMBER(REFUND_AMOUNT) > (
        SELECT TO_NUMBER(SELLING_PRICE) FROM STG_PRODUCTS p
        WHERE p.PRODUCT_ID = (
            SELECT PRODUCT_ID FROM STG_ORDERS o
            WHERE o.ORDER_ID = r.ORDER_ID
            AND ROWNUM = 1
        )
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_RETURNS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' refund amounts fixed');

    -- V28: Future return date — order date + 10 days
    UPDATE STG_RETURNS r
    SET RETURN_DATE = (
        SELECT TO_CHAR(TO_DATE(ORDER_DATE, 'DD-MON-YYYY') + 10, 'DD-MON-YYYY')
        FROM STG_ORDERS o
        WHERE o.ORDER_ID = r.ORDER_ID
        AND ROWNUM = 1
    )
    WHERE ORDER_ID IS NOT NULL
    AND TO_DATE(RETURN_DATE, 'DD-MON-YYYY') > SYSDATE;

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_RETURNS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' future return dates fixed');

    -- V31: Return date before order date — order date + 10 days
    UPDATE STG_RETURNS r
    SET RETURN_DATE = (
        SELECT TO_CHAR(TO_DATE(ORDER_DATE, 'DD-MON-YYYY') + 10, 'DD-MON-YYYY')
        FROM STG_ORDERS o
        WHERE o.ORDER_ID = r.ORDER_ID
        AND ROWNUM = 1
    )
    WHERE ORDER_ID IS NOT NULL
    AND TO_DATE(RETURN_DATE, 'DD-MON-YYYY') < (
        SELECT TO_DATE(ORDER_DATE, 'DD-MON-YYYY')
        FROM STG_ORDERS o
        WHERE o.ORDER_ID = r.ORDER_ID
        AND ROWNUM = 1
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_RETURNS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' return dates before order date fixed');

    -- V32: Refund amount greater than order total — set selling price
    UPDATE STG_RETURNS r
    SET REFUND_AMOUNT = (
        SELECT SELLING_PRICE FROM STG_PRODUCTS p
        WHERE p.PRODUCT_ID = (
            SELECT PRODUCT_ID FROM STG_ORDERS o
            WHERE o.ORDER_ID = r.ORDER_ID
            AND ROWNUM = 1
        )
    )
    WHERE ORDER_ID IS NOT NULL
    AND TO_NUMBER(REFUND_AMOUNT) > (
        SELECT TO_NUMBER(QUANTITY) * TO_NUMBER(UNIT_PRICE)
        FROM STG_ORDERS o
        WHERE o.ORDER_ID = r.ORDER_ID
        AND ROWNUM = 1
    );

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_RETURNS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' refund amounts exceeding order total fixed');

    -- V33: Return for order with PENDING status — set order status to UNKNOWN
    UPDATE STG_ORDERS
    SET ORDER_STATUS = 'UNKNOWN'
    WHERE ORDER_ID IN (SELECT ORDER_ID FROM STG_RETURNS WHERE ORDER_ID IS NOT NULL)
    AND ORDER_STATUS = 'Pending';

    v_count := SQL%ROWCOUNT;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('STG_ORDERS', 'VALIDATE', 'BATCH', SYSDATE, v_count || ' pending orders with returns set to UNKNOWN');

    COMMIT;

END;
/
--EXEC SP_VALIDATE_DATA;