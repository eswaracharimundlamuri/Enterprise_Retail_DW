CREATE TABLE stg_customers (
    customer_id     VARCHAR2(50),
    customer_name   VARCHAR2(100),
    email           VARCHAR2(150),
    phone           VARCHAR2(20),
    city            VARCHAR2(100),
    state           VARCHAR2(100),
    country         VARCHAR2(100),
    signup_date     VARCHAR2(50),
    updated_at      VARCHAR2(50),
    load_timestamp  DATE DEFAULT SYSDATE,
    load_status     VARCHAR2(20) DEFAULT 'PENDING'
);

CREATE TABLE stg_products (
    product_id      VARCHAR2(50),
    product_name    VARCHAR2(150),
    category        VARCHAR2(100),
    brand           VARCHAR2(100),
    supplier        VARCHAR2(150),
    cost_price      VARCHAR2(50),
    selling_price   VARCHAR2(50),
    stock_quantity  VARCHAR2(50),
    updated_at      VARCHAR2(50),
    load_timestamp  DATE DEFAULT SYSDATE,
    load_status     VARCHAR2(20) DEFAULT 'PENDING'
);

CREATE TABLE stg_stores (
    store_id        VARCHAR2(50),
    store_name      VARCHAR2(150),
    city            VARCHAR2(100),
    state           VARCHAR2(100),
    manager_name    VARCHAR2(100),
    opening_date    VARCHAR2(50),
    updated_at      VARCHAR2(50),
    load_timestamp  DATE DEFAULT SYSDATE,
    load_status     VARCHAR2(20) DEFAULT 'PENDING'
);

CREATE TABLE stg_orders (
    order_id            VARCHAR2(50),
    customer_id         VARCHAR2(50),
    product_id          VARCHAR2(50),
    store_id            VARCHAR2(50),
    order_date          VARCHAR2(50),
    quantity            VARCHAR2(50),
    unit_price          VARCHAR2(50),
    discount            VARCHAR2(50),
    payment_mode        VARCHAR2(100),
    shipping_address    VARCHAR2(255),
    order_status        VARCHAR2(50),
    updated_at          VARCHAR2(50),
    load_timestamp      DATE DEFAULT SYSDATE,
    load_status         VARCHAR2(20) DEFAULT 'PENDING'
);

CREATE TABLE stg_returns (
    return_id       VARCHAR2(50),
    order_id        VARCHAR2(50),
    return_reason   VARCHAR2(255),
    return_date     VARCHAR2(50),
    refund_amount   VARCHAR2(50),
    load_timestamp  DATE DEFAULT SYSDATE,
    load_status     VARCHAR2(20) DEFAULT 'PENDING'
);


INSERT INTO ER_WATERMARK VALUES ('STG_CUSTOMERS', TO_DATE('01-JAN-2000','DD-MON-YYYY'), SYSDATE);
INSERT INTO ER_WATERMARK VALUES ('STG_PRODUCTS', TO_DATE('01-JAN-2000','DD-MON-YYYY'), SYSDATE);
INSERT INTO ER_WATERMARK VALUES ('STG_STORES', TO_DATE('01-JAN-2000','DD-MON-YYYY'), SYSDATE);
INSERT INTO ER_WATERMARK VALUES ('STG_ORDERS', TO_DATE('01-JAN-2000','DD-MON-YYYY'), SYSDATE);
INSERT INTO ER_WATERMARK VALUES ('STG_RETURNS', TO_DATE('01-JAN-2000','DD-MON-YYYY'), SYSDATE);
COMMIT;



-- Check row counts in all staging tables
SELECT 'STG_CUSTOMERS' AS TABLE_NAME, COUNT(*) AS TOTAL_ROWS FROM STG_CUSTOMERS
UNION ALL
SELECT 'STG_PRODUCTS',                COUNT(*)               FROM STG_PRODUCTS
UNION ALL
SELECT 'STG_STORES',                  COUNT(*)               FROM STG_STORES
UNION ALL
SELECT 'STG_ORDERS',                  COUNT(*)               FROM STG_ORDERS
UNION ALL
SELECT 'STG_RETURNS',                 COUNT(*)               FROM STG_RETURNS;


SELECT 'STG_CUSTOMERS' AS TABLE_NAME, LOAD_STATUS, COUNT(*) AS COUNT FROM STG_CUSTOMERS GROUP BY LOAD_STATUS
UNION ALL
SELECT 'STG_PRODUCTS',                LOAD_STATUS, COUNT(*) FROM STG_PRODUCTS GROUP BY LOAD_STATUS
UNION ALL
SELECT 'STG_STORES',                  LOAD_STATUS, COUNT(*) FROM STG_STORES GROUP BY LOAD_STATUS
UNION ALL
SELECT 'STG_ORDERS',                  LOAD_STATUS, COUNT(*) FROM STG_ORDERS GROUP BY LOAD_STATUS
UNION ALL
SELECT 'STG_RETURNS',                 LOAD_STATUS, COUNT(*) FROM STG_RETURNS GROUP BY LOAD_STATUS;


SELECT 'STG_CUSTOMERS' AS TABLE_NAME, MIN(LOAD_TIMESTAMP) AS FIRST_LOAD, MAX(LOAD_TIMESTAMP) AS LAST_LOAD FROM STG_CUSTOMERS
UNION ALL
SELECT 'STG_PRODUCTS',                MIN(LOAD_TIMESTAMP),               MAX(LOAD_TIMESTAMP)              FROM STG_PRODUCTS
UNION ALL
SELECT 'STG_STORES',                  MIN(LOAD_TIMESTAMP),               MAX(LOAD_TIMESTAMP)              FROM STG_STORES
UNION ALL
SELECT 'STG_ORDERS',                  MIN(LOAD_TIMESTAMP),               MAX(LOAD_TIMESTAMP)              FROM STG_ORDERS
UNION ALL
SELECT 'STG_RETURNS',                 MIN(LOAD_TIMESTAMP),               MAX(LOAD_TIMESTAMP)              FROM STG_RETURNS;











