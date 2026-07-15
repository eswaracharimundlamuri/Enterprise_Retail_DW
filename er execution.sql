--Execution statement---
EXEC SP_CLEAN_DUPLICATES;

EXEC SP_CLEAN_NULLS;

EXEC SP_VALIDATE_DATA;

EXEC SP_STANDARDIZE_DATA;

EXEC SP_LOAD_STG_TO_ER;

EXEC SP_RUN_FULL_LOAD;

select * from stg_customers;
select * from stg_products;
select * from stg_stores;
select * from stg_orders;
select * from stg_returns;





EXEC SP_MASTER_PIPELINE;

