select count (*) from SNOWFLAKE_SAMPLE_DATA.TPCDS_SF10TCL.CATALOG_PAGE;
select *  from SNOWFLAKE_SAMPLE_DATA.TPCDS_SF10TCL.CATALOG_PAGE;

use database SNOWFLAKE_SAMPLE_DATA;
use schema TPCDS_SF10TCL;
describe table CATALOG_PAGE;

create warehouse my_1_warehouse;
drop warehouse my_1_warehouse;

use warehouse my_1_warehouse;
use database MYSF;
use schema PUBLIC;
use schema  MYSCHEMA;

create or replace table employees (
    id integer,
    name varchar(50),
    department varchar(50),
    salary integer
);


insert into MYSF.MYSCHEMA.EMPLOYEES (id , name, department, salary)
values  (1,'John Doe', 'HR', 50000),
        (2,'Jane Doe', 'HR', 50000),
        (3,'Bob  Doe', 'IT', 50000);
select * from MYSF.MYSCHEMA.EMPLOYEES;

create or replace view it_EMPLOYEES as
select * from MYSF.MYSCHEMA.EMPLOYEES
where department = 'IT';

select * from MYSF.MYSCHEMA.it_EMPLOYEES;

create or replace secure view HR_EMPLOYEES as
select * from MYSF.MYSCHEMA.EMPLOYEES
where department = 'HR';


create or replace table customer (
    id integer,
    name varchar(50),
    age varchar(50),
    state varchar(50)
);

insert into MYSF.MYSCHEMA.customer (id , name, age, state)
values  (1,'John Doe', 30, 'OPEN'),
        (2,'Jane Doe', 40, 'OPEN'),
        (3,'Bob  Doe', 45, 'OPEN');

// TABLE stage
list @%customer;

list @~;
list @MYSF.MYSCHEMA.CUSTOMER_STAGE;



create or replace table employees (
    employee_id integer,
    department_id integer,
    name varchar(50),MYSF.MYSCHEMA.HR_EMPLOYEES
    age integer,
    gender varchar(10),
    salary integer,
    hire_date varchar(10)
);

select * from MYSF.MYSCHEMA.EMPLOYEES ;

copy into employees from @MYSF.MYSCHEMA.CUSTOMER_STAGE file_format= (TYPE = 'csv',skip_header=1);



 create or replace FILE FORMAT  CSV_FORMAT
 TYPE ='CSV'
 FIELD_DELIMITER =','
 RECORD_DELIMITER ='\n'
 SKIP_HEADER = 1;
truncate table MYSF.MYSCHEMA.EMPLOYEES ;
 copy into employees from @MYSF.MYSCHEMA.CUSTOMER_STAGE file_format= (FORMAT_NAME = CSV_FORMAT);

create stage my_first_s3_stage
url='s3://mybucket/encrypted_files/'
CREDENTIALS = (aws_key_id='*****' aws_secret_key='******')
ENCRYPTION = (master_key= '*********')
FILE_Format = CSV_FORMAT


copy into data_table from @my_first_s3_stage pattern='.*sales.*.csv'

// snowpipe m_batch
create pipe if not exists first_pipe as copy into MYSF.MYSCHEMA.EMPLOYEES from @MYSF.MYSCHEMA.CUSTOMER_STAGE file_format= (FORMAT_NAME = SV_FORMAT);

// pipe auto
create pipe  f_auto_pipe  auto_ingest = true
as copy into MYSF.MYSCHEMA.EMPLOYEES from @MYSF.MYSCHEMA.CUSTOMER_STAGE ffile_format= (TYPR = 'JSON');

////// CONNECTION FROM ASW3 TO SNOWFLAKE SET UP
///STEP1 CREATE A ROLE IN AWS3 IN IAM
//STEP 2
create or replace stage integration s3_int_stage
 TYPE= EXTERNAL_STAGE
 STORAGE_PROVIDER = 'S3'
 ENABLE = TRUE
 STORAGE_ASW_ROLE_ARN = 'arn:aws:iam::298864468884:role:snowflakerole' // copy from aws arm in the role
 STORAGE_ALLOWED_LOCATIONS= ('s3//file_xxx_bucket/')

Desc INTEGRATION s3_int_stage;
//STEP3 BACK TO ASWS
//AFTER Desc INTEGRATION , COPY THE THIS VALUE FROM STORAGE_AWS_EXTRERNAL_ID , STORAGE_AWS_IAMUSER_ARN TO ASW ROLE "TRUST RELATIONSHIP" EDIT POLIC
//STEP4 CREATE STAGE FOR CONNECTION
 create stage my_SECOND_s3_stage
  STORAGE_INTEGRATION = s3_int_stage
  url='s3//file_xxx_bucket/'
  FILE_Format = CSV_FORMAT

//////s3 +pipe+stage+ use the same bucket + other user
/**Step 1 create a folder in aws3 in the same bucket +
in the trust entity type select "aws account
add permissins policy
Step2 look  up
STep 3 look up   create stage my_json_s3_stage
**/
//Step4 create pipe
 create or replace pipe s3_json_pipe
 auto_ingest= true as
 cope into raw_event
 from @my_json_s3_stage
 file_format= (format_name= json_format)

 SELECT SYSTEM@PIPE_STATUS('s3_json_pipe');
 SHOW PIPES;
// GET NOTIFICATION_CHANNEL VALUE IN AWS S3 BUCKET ,CREATE AEVENT NOTIFICATION ..SQL QUEUE
//UPLOAD FILE WAIT 30 SEC

/////  STEREAMS
//STREAM TABLE FIND THOSE
//METADATE$ACTION = dml
//METADATE$ISUPDATE= DELETE + INSERT
//METADATE$ROW_ID UNIQUE ROW ID

TYPE STREAM
// STANDARD_STREAM
CREATE OR REPLACE STREAM STANDARD_STREAM ON TABLE customer;
SELECT * FROM STANDARD_STREAM;
// APPEND_ONLY
CREATE OR REPLACE STREAM APPEND_ONLY_STREAM ON TABLE customer APPEND_ONLY= TRUE;
// IT WILL BE FASTER
INSERT INTO TAGET_TABLE2
SELECT ID, NAME, CREATE_DATE FROM  APPEND_ONLY_STREAM
// INSERT_ONLY ONLY FOR EXTERNAL TABLE

///TASKS
// SCHEDULE , WAREHOUSE CODE (SP), CONDITION
CREATE TASK S_T_TASK
WAREHOUSE = COMPUTE_WH
SCHEDULE = '1 MINUTE' // SCHEDULE = 'USING CRON *10 * * SUN UTC'
AS
    INSERT INTO TAGET_TABLE
    SELECT * FROM SOURCE_TABLE S
        LEFT JOIN TAGET_TABLE T ON S.ID = B.ID
    WHERE BID = NULL;
SHOW TASKS;
ALTER TASK S_T_TASK RESUME;
SELECT * FROM TABLE (INFORMATION_SCHEMA.TASK_HISTORY(TASK_NAME => 'S_T_TASK'));

////TIME TRAVEL -- FAIL_SAFE (7)
CREATE TABLE T1 (C1 INT )
SET DATA_RETENTION_TIME_IN_DAYS=30;
ALTER TABLE C1 SET DATA_RETENTION_TIME_IN_DAYS=60;

SELECT * FROM T1 AT (TIMESTAMP => '2025-01-01 00:00:01'::TIMESTAMP)
SELECT * FROM T1 BEFORE (STATEMENT 'UUID' )

