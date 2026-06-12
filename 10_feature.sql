-- QUALIFY
    --old way fetch top 3 youngest people
    select * from (
        SELECT name, age,  RANK() OVER (ORDER BY age DESC) AS rnk  fROM people
              ) WHERE rnk <= 3
    --new way
    SELECT name, age,
        RANK() OVER (ORDER BY age DESC) AS rnk
        fROM people
    QUALIFY rnk <= 3

--- SAMPLE
    select * from order sample (10 rows) ;
    select * from order sample (50) ;  -- 50%

---UNPIVOT
    select * from monthly_sales;
    select product_id,product_name, month, sales from monthly_sales
    unpivot (
        sales for month in (jan_sales, feb_sales, mar_sales, apr_sales,
                    may_sales, jun_sales, jul_sales, aug_sales, sep_sales, oct_sales, nov_sales, dec_sales)
    ) ;

---PIVOT
    select * from sales_2025 pivot (sum(sales) for month in
     ('Jan' as jan_sales, 'Feb' as feb_sales, 'Mar' as mar_sales)) ;

---Clone

    select * from DEPARTMENT_PROD.PUBLIC.tax_2025;
    create database DEPARTMENT_PROD clone DEPARTMENT_TEST;
    --user DEPARTMENT_PROD.TEST;

    --it is fixing in test table
    create or replace table DEPARTMENT_TEST.PUBLIC.tax_2025
    as select TAX_ID,PERSON_ID,TAX_DATE
    ,CASE WHEN TO_CHAR (TAX_DATE,'yyyy-mm-dd') in ('2025-12-21','2025-12-22')
        then TAX_AMOUNT* 0.05 else TAX_AMOUNT
        end as TAX_AMOUNT
     from DEPARTMENT_PROD.PUBLIC.tax_2025;

    -- copy back prod
    create or replace table DEPARTMENT_PROD.PUBLIC.tax_2025
    clone  DEPARTMENT_TEST.PUBLIC.tax_2025

--time travel 1
    select current_Timepstamp(); -- 2026-05-10 21:10:02.786
    -- modify data in prod
    update DEPARTMENT_PROD.PUBLIC.tax_2025      ---'01c5007a-0005-43c8-0001-7b7e00018b36'
        set TAX_AMOUNT = TAX_AMOUNT * 0.05
        where TAX_ID = 13211212;
    --sleep for 10 seconds
    --check the data at 10 seconds ago
    select * from DEPARTMENT_PROD.PUBLIC.tax_2025 at (offset => -10) ;
    select * from DEPARTMENT_PROD.PUBLIC.tax_2025  at (timestamp => '2025-12-21 00:00:00' :: timestamp_ltz) ;

 --time travel 2
    drop table DEPARTMENT_PROD.PUBLIC.tax_2025;
    undrop table DEPARTMENT_PROD.PUBLIC.tax_2025;

-- result_scan
    select * from DEPARTMENT_PROD.PUBLIC.tax_2025;
    select * from result_scan('01c5007a-0005-43c8-0001-7b7e00018b36');
    select * from result_scan(last_query_id(-1));

--– TABLE(GENERATOR()) -- test data generator
    select 1 , seq4 (), random()  from table(generator(rowcount => 10));
    select 1 , seq4 (), random() ,uniform (1,5,random()) from table(generator(timelimit => 10));
    select uniform (1,5,random())
        when 1 then 'A'
        when 2 then 'B'
        when 3 then 'C'
        when 4 then 'D'
        else 'E' end as category
      , uniform (50000,70000,random()) as salary
    from table(generator(rowcount => 100));
--- LATERAL FLATTEN
    select id , raw_data:sku, raw_data:name as product_name, raw_data:colors
    lf.index ,  lf.value ::string
    from DEPARTMENT_PROD.PUBLIC.product,
    join lateral flatten(input => raw_data:colors) lff ;

    select id , raw_data:sku, raw_data:name as product_name, raw_data:colors
    lf.index ,  lf.value ::string
    from DEPARTMENT_PROD.PUBLIC.product,
    join lateral flatten(input => raw_data:color, outer =>True) lff ;

    select id , raw_data:sku::string , raw_data:name::string as product_name, raw_data:colors
    lf.key ,  lf.value ::string
    from DEPARTMENT_PROD.PUBLIC.product,
    join lateral flatten(input => raw_data:specs) lff ;

-- 2 level flatten
    with cte as (
            select id , raw_data:sku, raw_data:name as product_name, raw_data:colors
            lf.index , lf.value, lf.value:color, lf.value:stock, lf.value:extras as extras_i
            from DEPARTMENT_PROD.PUBLIC.product,
            join lateral flatten(input => raw_data:variants) lff ;
    )
    select cte.*, lff.value::string  from cte
     join lateral flatten(input => cte:extras_i) lff ;

--  SPLIT_TO_TABLE
    select  es.* , stt.value from DEPARTMENT_PROD.PUBLIC.employee_skills es
    join lateral split_to_table(es.skills,',') stt
