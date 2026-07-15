-- ============================================================
-- STEP 1: Error Log Table for Pipeline Failures
-- ============================================================

CREATE TABLE ER_PIPELINE_ERROR_LOG (
    ERROR_ID        NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    PROCEDURE_NAME  VARCHAR2(100)   NOT NULL,
    ERROR_CODE      NUMBER,
    ERROR_MESSAGE   VARCHAR2(4000),
    ERROR_AT        DATE            DEFAULT SYSDATE
);
/

-- ============================================================
-- STEP 2: Master Pipeline Procedure with Error Handling
-- Runs everything in correct sequence with error trapping
-- ============================================================

CREATE OR REPLACE PROCEDURE SP_MASTER_PIPELINE
AS
    v_step      VARCHAR2(100);
    v_err_code  NUMBER;
    v_err_msg   VARCHAR2(4000);
BEGIN

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('PIPELINE', 'START', 'BATCH', SYSDATE, 'Master pipeline started');
    COMMIT;

    BEGIN
        v_step := 'SP_CLEAN_DUPLICATES';
        SP_CLEAN_DUPLICATES;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    BEGIN
        v_step := 'SP_CLEAN_NULLS';
        SP_CLEAN_NULLS;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    BEGIN
        v_step := 'SP_VALIDATE_DATA';
        SP_VALIDATE_DATA;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    BEGIN
        v_step := 'SP_STANDARDIZE_DATA';
        SP_STANDARDIZE_DATA;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    BEGIN
        v_step := 'SP_LOAD_STG_TO_ER';
        SP_LOAD_STG_TO_ER;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    BEGIN
        v_step := 'SP_LOAD_ER_TO_DIM';
        SP_LOAD_ER_TO_DIM;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    BEGIN
        v_step := 'SP_SCD2_CUSTOMER';
        SP_SCD2_CUSTOMER;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    BEGIN
        v_step := 'SP_LOAD_FACT_SALES';
        SP_LOAD_FACT_SALES;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    BEGIN
        v_step := 'SP_UPDATE_WATERMARK';
        SP_UPDATE_WATERMARK;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    BEGIN
        v_step := 'SP_REFRESH_MV';
        SP_REFRESH_MV;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    BEGIN
        v_step := 'SP_DATA_QUALITY_CHECK';
        SP_DATA_QUALITY_CHECK;
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            v_err_code := SQLCODE;
            v_err_msg := SQLERRM;
            ROLLBACK;
            INSERT INTO ER_PIPELINE_ERROR_LOG (PROCEDURE_NAME, ERROR_CODE, ERROR_MESSAGE)
            VALUES (v_step, v_err_code, v_err_msg);
            COMMIT;
            RAISE;
    END;

    INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
    VALUES ('PIPELINE', 'COMPLETE', 'BATCH', SYSDATE, 'Master pipeline completed successfully');
    COMMIT;

EXCEPTION
    WHEN OTHERS THEN
        v_err_code := SQLCODE;
        v_err_msg := SQLERRM;
        INSERT INTO ER_AUDIT_LOG (TABLE_NAME, OPERATION, RECORD_ID, PERFORMED_AT, REMARKS)
        VALUES ('PIPELINE', 'FAILED', 'BATCH', SYSDATE, 'Pipeline failed at step: ' || v_step || ' Error: ' || v_err_msg);
        COMMIT;
END;
/

-- ============================================================
-- STEP 3: Schedule the Master Pipeline Job
-- Runs daily at 2:00 AM
-- ============================================================

BEGIN
    DBMS_SCHEDULER.CREATE_JOB (
        job_name        => 'JOB_MASTER_PIPELINE',
        job_type        => 'PLSQL_BLOCK',
        job_action      => 'BEGIN SP_MASTER_PIPELINE; END;',
        start_date      => TRUNC(SYSDATE + 1) + 2/24,
        repeat_interval => 'FREQ=DAILY; BYHOUR=2; BYMINUTE=0; BYSECOND=0',
        enabled         => TRUE,
        comments        => 'Daily ETL pipeline - cleaning, loading, quality check at 2 AM'
    );
END;
/

-- ============================================================
-- STEP 4: Pipeline Monitoring Views
-- ============================================================

-- View: Pipeline Run History
CREATE OR REPLACE VIEW VW_PIPELINE_HISTORY AS
SELECT TABLE_NAME,
       OPERATION,
       PERFORMED_AT,
       REMARKS
FROM ER_AUDIT_LOG
WHERE TABLE_NAME = 'PIPELINE'
ORDER BY PERFORMED_AT DESC;
/

-- View: Pipeline Error History
CREATE OR REPLACE VIEW VW_PIPELINE_ERRORS AS
SELECT ERROR_ID,
       PROCEDURE_NAME,
       ERROR_CODE,
       ERROR_MESSAGE,
       ERROR_AT
FROM ER_PIPELINE_ERROR_LOG
ORDER BY ERROR_AT DESC;
/

-- View: Last Pipeline Run Status
CREATE OR REPLACE VIEW VW_PIPELINE_LAST_RUN AS
SELECT OPERATION AS STATUS,
       PERFORMED_AT AS RUN_TIME,
       REMARKS
FROM ER_AUDIT_LOG
WHERE TABLE_NAME = 'PIPELINE'
AND PERFORMED_AT = (
    SELECT MAX(PERFORMED_AT) FROM ER_AUDIT_LOG WHERE TABLE_NAME = 'PIPELINE'
);
/

-- View: Scheduled Job Status
CREATE OR REPLACE VIEW VW_SCHEDULED_JOBS AS
SELECT JOB_NAME,
       STATE,
       ENABLED,
       NEXT_RUN_DATE,
       LAST_START_DATE,
       LAST_RUN_DURATION,
       RUN_COUNT,
       FAILURE_COUNT,
       COMMENTS
FROM USER_SCHEDULER_JOBS
WHERE JOB_NAME = 'JOB_MASTER_PIPELINE';
/

-- View: Job Run Details
CREATE OR REPLACE VIEW VW_JOB_RUN_DETAILS AS
SELECT JOB_NAME,
       STATUS,
       ACTUAL_START_DATE,
       RUN_DURATION,
       ADDITIONAL_INFO
FROM USER_SCHEDULER_JOB_RUN_DETAILS
WHERE JOB_NAME = 'JOB_MASTER_PIPELINE'
ORDER BY ACTUAL_START_DATE DESC;
/

-- ============================================================
-- STEP 5: Job Management Commands
-- ============================================================

-- Check job status
-- SELECT * FROM VW_SCHEDULED_JOBS;

-- Check job run history
-- SELECT * FROM VW_JOB_RUN_DETAILS;

-- Check last pipeline run
-- SELECT * FROM VW_PIPELINE_LAST_RUN;

-- Check pipeline errors
-- SELECT * FROM VW_PIPELINE_ERRORS;

-- Check full pipeline history
-- SELECT * FROM VW_PIPELINE_HISTORY;

-- Run job immediately (without waiting for schedule)
--EXEC DBMS_SCHEDULER.RUN_JOB('JOB_MASTER_PIPELINE');

-- Stop the job
-- EXEC DBMS_SCHEDULER.DISABLE('JOB_MASTER_PIPELINE');

-- Start the job again
-- EXEC DBMS_SCHEDULER.ENABLE('JOB_MASTER_PIPELINE');

-- Delete the job
-- EXEC DBMS_SCHEDULER.DROP_JOB('JOB_MASTER_PIPELINE');

-- Change schedule to every 6 hours
-- BEGIN
--     DBMS_SCHEDULER.SET_ATTRIBUTE('JOB_MASTER_PIPELINE', 'repeat_interval', 'FREQ=HOURLY; INTERVAL=6');
-- END;
-- /

-- Change schedule to every Monday at 3 AM
-- BEGIN
--     DBMS_SCHEDULER.SET_ATTRIBUTE('JOB_MASTER_PIPELINE', 'repeat_interval', 'FREQ=WEEKLY; BYDAY=MON; BYHOUR=3');
-- END;
-- /
