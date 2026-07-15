CREATE TABLE DIM_DATE (
    DATE_ID         NUMBER          PRIMARY KEY,
    FULL_DATE       DATE            NOT NULL,
    DAY_NAME        VARCHAR2(20)    NOT NULL,
    DAY_OF_WEEK     NUMBER(1)       NOT NULL,
    DAY_OF_MONTH    NUMBER(2)       NOT NULL,
    WEEK_OF_YEAR    NUMBER(2)       NOT NULL,
    MONTH_NUMBER    NUMBER(2)       NOT NULL,
    MONTH_NAME      VARCHAR2(20)    NOT NULL,
    QUARTER         NUMBER(1)       NOT NULL,
    YEAR            NUMBER(4)       NOT NULL,
    IS_WEEKEND      CHAR(1)         NOT NULL,
    FISCAL_QUARTER  NUMBER(1)       NOT NULL,
    FISCAL_YEAR     NUMBER(4)       NOT NULL,

    CONSTRAINT chk_dim_weekend CHECK (IS_WEEKEND IN ('Y','N')),
    CONSTRAINT chk_dim_quarter CHECK (QUARTER BETWEEN 1 AND 4),
    CONSTRAINT chk_dim_fquarter CHECK (FISCAL_QUARTER BETWEEN 1 AND 4)
);



CREATE TABLE DIM_CUSTOMER (
    CUSTOMER_KEY    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    CUSTOMER_ID     NUMBER          NOT NULL,
    CUSTOMER_NAME   VARCHAR2(100)   NOT NULL,
    EMAIL           VARCHAR2(150),
    PHONE           VARCHAR2(20),
    CITY            VARCHAR2(100),
    STATE           VARCHAR2(100),
    COUNTRY         VARCHAR2(100)   NOT NULL,
    SIGNUP_DATE     DATE            NOT NULL,
    TENURE_YEARS    NUMBER(5,2),
    IS_ACTIVE       CHAR(1)         DEFAULT 'Y',
    EFFECTIVE_DATE  DATE            DEFAULT SYSDATE,
    EXPIRY_DATE     DATE            DEFAULT TO_DATE('31-DEC-9999','DD-MON-YYYY'),
    IS_CURRENT      CHAR(1)         DEFAULT 'Y',

    CONSTRAINT chk_dim_cust_active CHECK (IS_ACTIVE IN ('Y','N')),
    CONSTRAINT chk_dim_cust_current CHECK (IS_CURRENT IN ('Y','N'))
);



CREATE TABLE DIM_PRODUCT (
    PRODUCT_KEY     NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    PRODUCT_ID      NUMBER          NOT NULL,
    PRODUCT_NAME    VARCHAR2(150)   NOT NULL,
    CATEGORY        VARCHAR2(100)   NOT NULL,
    BRAND           VARCHAR2(100),
    SUPPLIER        VARCHAR2(150),
    COST_PRICE      NUMBER(10,2)    NOT NULL,
    SELLING_PRICE   NUMBER(10,2)    NOT NULL,
    STOCK_QUANTITY  NUMBER          DEFAULT 0,
    MARGIN_PERCENTAGE NUMBER(5,2),
    STOCK_STATUS    VARCHAR2(20),

    CONSTRAINT chk_dim_prod_stock CHECK (STOCK_STATUS IN ('IN STOCK','LOW STOCK','OUT OF STOCK'))
);



CREATE TABLE DIM_STORE (
    STORE_KEY       NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    STORE_ID        NUMBER          NOT NULL,
    STORE_NAME      VARCHAR2(150)   NOT NULL,
    CITY            VARCHAR2(100),
    STATE           VARCHAR2(100),
    MANAGER_NAME    VARCHAR2(100),
    OPENING_DATE    DATE,
    STORE_AGE_YEARS NUMBER(5,2)
);



CREATE TABLE FACT_SALES (
    SALES_KEY       NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    DATE_ID         NUMBER          NOT NULL,
    CUSTOMER_KEY    NUMBER          NOT NULL,
    PRODUCT_KEY     NUMBER          NOT NULL,
    STORE_KEY       NUMBER,
    ORDER_ID        NUMBER          NOT NULL,
    QUANTITY        NUMBER          NOT NULL,
    UNIT_PRICE      NUMBER(10,2)    NOT NULL,
    DISCOUNT        NUMBER(5,2)     DEFAULT 0,
    TOTAL_AMOUNT    NUMBER(12,2)    NOT NULL,
    DISCOUNT_AMOUNT NUMBER(12,2)    DEFAULT 0,
    NET_AMOUNT      NUMBER(12,2)    NOT NULL,
    PROFIT          NUMBER(12,2),

    CONSTRAINT fk_fact_date     FOREIGN KEY (DATE_ID)       REFERENCES DIM_DATE(DATE_ID),
    CONSTRAINT fk_fact_customer FOREIGN KEY (CUSTOMER_KEY)  REFERENCES DIM_CUSTOMER(CUSTOMER_KEY),
    CONSTRAINT fk_fact_product  FOREIGN KEY (PRODUCT_KEY)   REFERENCES DIM_PRODUCT(PRODUCT_KEY),
    CONSTRAINT fk_fact_store    FOREIGN KEY (STORE_KEY)     REFERENCES DIM_STORE(STORE_KEY)
);



CREATE INDEX idx_fact_date ON FACT_SALES(DATE_ID);
CREATE INDEX idx_fact_customer ON FACT_SALES(CUSTOMER_KEY);
CREATE INDEX idx_fact_product ON FACT_SALES(PRODUCT_KEY);
CREATE INDEX idx_fact_store ON FACT_SALES(STORE_KEY);
CREATE INDEX idx_fact_order ON FACT_SALES(ORDER_ID);
CREATE INDEX idx_dim_cust_id ON DIM_CUSTOMER(CUSTOMER_ID);
CREATE INDEX idx_dim_prod_id ON DIM_PRODUCT(PRODUCT_ID);
CREATE INDEX idx_dim_store_id ON DIM_STORE(STORE_ID);
CREATE INDEX idx_dim_date_year ON DIM_DATE(YEAR);
CREATE INDEX idx_dim_date_month ON DIM_DATE(MONTH_NUMBER);
CREATE INDEX idx_dim_date_quarter ON DIM_DATE(QUARTER);




------------------------------Insert ------------------------------







DECLARE
    v_date      DATE;
    v_end_date  DATE;
    v_month     NUMBER;
BEGIN
    v_date     := TO_DATE('01-JAN-2015','DD-MON-YYYY');
    v_end_date := TO_DATE('31-DEC-2030','DD-MON-YYYY');

    WHILE v_date <= v_end_date LOOP

        v_month := EXTRACT(MONTH FROM v_date);

        INSERT INTO DIM_DATE (
            DATE_ID,
            FULL_DATE,
            DAY_NAME,
            DAY_OF_WEEK,
            DAY_OF_MONTH,
            WEEK_OF_YEAR,
            MONTH_NUMBER,
            MONTH_NAME,
            QUARTER,
            YEAR,
            IS_WEEKEND,
            FISCAL_QUARTER,
            FISCAL_YEAR
        ) VALUES (
            TO_NUMBER(TO_CHAR(v_date, 'YYYYMMDD')),
            v_date,
            TO_CHAR(v_date, 'Day'),
            TO_NUMBER(TO_CHAR(v_date, 'D')),
            EXTRACT(DAY FROM v_date),
            TO_NUMBER(TO_CHAR(v_date, 'IW')),
            v_month,
            TO_CHAR(v_date, 'Month'),
            TO_NUMBER(TO_CHAR(v_date, 'Q')),
            EXTRACT(YEAR FROM v_date),
            CASE WHEN TO_CHAR(v_date, 'DY') IN ('SAT','SUN') THEN 'Y' ELSE 'N' END,
            CASE
                WHEN v_month BETWEEN 4 AND 6  THEN 1
                WHEN v_month BETWEEN 7 AND 9  THEN 2
                WHEN v_month BETWEEN 10 AND 12 THEN 3
                ELSE 4
            END,
            CASE
                WHEN v_month >= 4 THEN EXTRACT(YEAR FROM v_date)
                ELSE EXTRACT(YEAR FROM v_date) - 1
            END
        );

        v_date := v_date + 1;

    END LOOP;

    COMMIT;
END;
/



SELECT COUNT(*) FROM DIM_DATE;
SELECT MIN(FULL_DATE), MAX(FULL_DATE) FROM DIM_DATE;
SELECT * FROM DIM_DATE WHERE ROWNUM <= 5;

 




