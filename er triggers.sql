CREATE OR REPLACE TRIGGER TRG_ER_CUSTOMERS_AUDIT
AFTER INSERT OR UPDATE OR DELETE ON ER_CUSTOMERS
FOR EACH ROW
DECLARE
    v_operation VARCHAR2(20);
    v_record_id VARCHAR2(50);
BEGIN
    IF INSERTING THEN
        v_operation := 'INSERT';
        v_record_id := TO_CHAR(:NEW.CUSTOMER_ID);
    ELSIF UPDATING THEN
        v_operation := 'UPDATE';
        v_record_id := TO_CHAR(:NEW.CUSTOMER_ID);
    ELSIF DELETING THEN
        v_operation := 'DELETE';
        v_record_id := TO_CHAR(:OLD.CUSTOMER_ID);
    END IF;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_CUSTOMERS', v_operation, v_record_id, SYSDATE, v_operation || ' on customer ' || v_record_id);
END;
/

CREATE OR REPLACE TRIGGER TRG_ER_PRODUCTS_AUDIT
AFTER INSERT OR UPDATE OR DELETE ON ER_PRODUCTS
FOR EACH ROW
DECLARE
    v_operation VARCHAR2(20);
    v_record_id VARCHAR2(50);
BEGIN
    IF INSERTING THEN
        v_operation := 'INSERT';
        v_record_id := TO_CHAR(:NEW.PRODUCT_ID);
    ELSIF UPDATING THEN
        v_operation := 'UPDATE';
        v_record_id := TO_CHAR(:NEW.PRODUCT_ID);
    ELSIF DELETING THEN
        v_operation := 'DELETE';
        v_record_id := TO_CHAR(:OLD.PRODUCT_ID);
    END IF;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_PRODUCTS', v_operation, v_record_id, SYSDATE, v_operation || ' on product ' || v_record_id);
END;
/

CREATE OR REPLACE TRIGGER TRG_ER_STORES_AUDIT
AFTER INSERT OR UPDATE OR DELETE ON ER_STORES
FOR EACH ROW
DECLARE
    v_operation VARCHAR2(20);
    v_record_id VARCHAR2(50);
BEGIN
    IF INSERTING THEN
        v_operation := 'INSERT';
        v_record_id := TO_CHAR(:NEW.STORE_ID);
    ELSIF UPDATING THEN
        v_operation := 'UPDATE';
        v_record_id := TO_CHAR(:NEW.STORE_ID);
    ELSIF DELETING THEN
        v_operation := 'DELETE';
        v_record_id := TO_CHAR(:OLD.STORE_ID);
    END IF;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_STORES', v_operation, v_record_id, SYSDATE, v_operation || ' on store ' || v_record_id);
END;
/

CREATE OR REPLACE TRIGGER TRG_ER_ORDERS_AUDIT
AFTER INSERT OR UPDATE OR DELETE ON ER_ORDERS
FOR EACH ROW
DECLARE
    v_operation VARCHAR2(20);
    v_record_id VARCHAR2(50);
BEGIN
    IF INSERTING THEN
        v_operation := 'INSERT';
        v_record_id := TO_CHAR(:NEW.ORDER_ID);
    ELSIF UPDATING THEN
        v_operation := 'UPDATE';
        v_record_id := TO_CHAR(:NEW.ORDER_ID);
    ELSIF DELETING THEN
        v_operation := 'DELETE';
        v_record_id := TO_CHAR(:OLD.ORDER_ID);
    END IF;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_ORDERS', v_operation, v_record_id, SYSDATE, v_operation || ' on order ' || v_record_id);
END;
/

CREATE OR REPLACE TRIGGER TRG_ER_RETURNS_AUDIT
AFTER INSERT OR UPDATE OR DELETE ON ER_RETURNS
FOR EACH ROW
DECLARE
    v_operation VARCHAR2(20);
    v_record_id VARCHAR2(50);
BEGIN
    IF INSERTING THEN
        v_operation := 'INSERT';
        v_record_id := TO_CHAR(:NEW.RETURN_ID);
    ELSIF UPDATING THEN
        v_operation := 'UPDATE';
        v_record_id := TO_CHAR(:NEW.RETURN_ID);
    ELSIF DELETING THEN
        v_operation := 'DELETE';
        v_record_id := TO_CHAR(:OLD.RETURN_ID);
    END IF;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('ER_RETURNS', v_operation, v_record_id, SYSDATE, v_operation || ' on return ' || v_record_id);
END;
/