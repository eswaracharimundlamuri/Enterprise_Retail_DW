CREATE TABLE er_audit_log (
    audit_id        NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    table_name      VARCHAR2(100)   NOT NULL,
    operation       VARCHAR2(20)    NOT NULL,
    record_id       VARCHAR2(50),
    performed_by    VARCHAR2(100)   DEFAULT USER,
    performed_at    DATE            DEFAULT SYSDATE,
    remarks         VARCHAR2(500)
);
CREATE TABLE ER_WATERMARK (
    TABLE_NAME      VARCHAR2(100)   PRIMARY KEY,
    LAST_LOAD_AT    DATE            NOT NULL,
    UPDATED_AT      DATE            DEFAULT SYSDATE
);

CREATE TABLE er_rejected_records (
    rejection_id    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    source_table    VARCHAR2(100)   NOT NULL,
    record_data     VARCHAR2(4000),
    rejection_reason VARCHAR2(500)  NOT NULL,
    rejected_at     DATE            DEFAULT SYSDATE,
    load_timestamp  DATE            DEFAULT SYSDATE
);
