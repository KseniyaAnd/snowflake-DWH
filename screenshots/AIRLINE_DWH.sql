create or replace database AIRLINE_DWH;

create or replace schema MART;

create or replace TABLE DIM_AIRPORT (
	AIRPORT_KEY NUMBER(38,0) NOT NULL autoincrement start 1 increment 1 noorder,
	AIRPORT_NAME VARCHAR(16777216),
	AIRPORT_COUNTRY_CODE VARCHAR(16777216),
	COUNTRY_NAME VARCHAR(16777216),
	AIRPORT_CONTINENT VARCHAR(16777216),
	CONTINENTS VARCHAR(16777216),
	ARRIVAL_AIRPORT VARCHAR(16777216),
	constraint PK_DIM_AIRPORT primary key (AIRPORT_KEY)
);
create or replace TABLE DIM_DATE (
	DATE_KEY NUMBER(38,0) NOT NULL,
	FULL_DATE DATE,
	YEAR NUMBER(38,0),
	QUARTER NUMBER(38,0),
	MONTH NUMBER(38,0),
	MONTH_NAME VARCHAR(16777216),
	DAY NUMBER(38,0),
	DAY_OF_WEEK NUMBER(38,0),
	DAY_NAME VARCHAR(16777216),
	primary key (DATE_KEY)
);
create or replace TABLE DIM_FLIGHT_STATUS (
	FLIGHT_STATUS_KEY NUMBER(38,0) NOT NULL autoincrement start 1 increment 1 noorder,
	FLIGHT_STATUS VARCHAR(16777216),
	constraint PK_DIM_FLIGHT_STATUS primary key (FLIGHT_STATUS_KEY)
);
create or replace TABLE DIM_PASSENGER (
	PASSENGER_KEY NUMBER(38,0) NOT NULL autoincrement start 1 increment 1 noorder,
	PASSENGER_ID VARCHAR(16777216),
	FIRST_NAME VARCHAR(16777216),
	LAST_NAME VARCHAR(16777216),
	GENDER VARCHAR(16777216),
	AGE NUMBER(38,0),
	NATIONALITY VARCHAR(16777216),
	constraint PK_DIM_PASSENGER primary key (PASSENGER_KEY)
);
create or replace TABLE DIM_PASSENGER_BACKUP (
	PASSENGER_KEY NUMBER(38,0),
	PASSENGER_ID VARCHAR(16777216),
	FIRST_NAME VARCHAR(16777216),
	LAST_NAME VARCHAR(16777216),
	GENDER VARCHAR(16777216),
	AGE NUMBER(38,0),
	NATIONALITY VARCHAR(16777216)
);
create or replace TABLE DIM_PILOT (
	PILOT_KEY NUMBER(38,0) NOT NULL autoincrement start 1 increment 1 noorder,
	PILOT_NAME VARCHAR(16777216),
	constraint PK_DIM_PILOT primary key (PILOT_KEY)
);
create or replace TABLE ETL_AUDIT_LOG (
	AUDIT_ID NUMBER(38,0) autoincrement start 1 increment 1 noorder,
	PROCEDURE_NAME VARCHAR(100),
	INSERTED_ROWS NUMBER(38,0) DEFAULT 0,
	UPDATED_ROWS NUMBER(38,0) DEFAULT 0,
	EXECUTION_TIME TIMESTAMP_NTZ(9) DEFAULT CURRENT_TIMESTAMP(),
	STATUS VARCHAR(20),
	ERROR_MESSAGE VARCHAR(1000),
	DELETED_ROWS NUMBER(38,0) DEFAULT 0
);
create or replace TABLE FACT_FLIGHTS (
	FLIGHT_FACT_KEY NUMBER(38,0) NOT NULL autoincrement start 1 increment 1 noorder,
	PASSENGER_KEY NUMBER(38,0),
	AIRPORT_KEY NUMBER(38,0),
	DATE_KEY NUMBER(38,0),
	PILOT_KEY NUMBER(38,0),
	FLIGHT_STATUS_KEY NUMBER(38,0),
	PASSENGER_COUNT NUMBER(38,0) DEFAULT 1,
	constraint PK_FACT_FLIGHTS primary key (FLIGHT_FACT_KEY)
);
create or replace TABLE TT_TEST_DDL (
	ID NUMBER(38,0),
	DESCRIPTION VARCHAR(16777216)
);
create or replace TABLE USER_REGION_ACCESS (
	USER_NAME VARCHAR(16777216),
	AIRPORT_CONTINENT VARCHAR(16777216)
);
create or replace secure view SECURE_FLIGHTS_V(
	FLIGHT_FACT_KEY,
	PASSENGER_COUNT,
	PASSENGER_ID,
	FIRST_NAME,
	LAST_NAME,
	GENDER,
	AGE,
	NATIONALITY,
	AIRPORT_NAME,
	AIRPORT_COUNTRY_CODE,
	COUNTRY_NAME,
	AIRPORT_CONTINENT,
	CONTINENTS,
	ARRIVAL_AIRPORT,
	FULL_DATE,
	YEAR,
	QUARTER,
	MONTH,
	MONTH_NAME,
	PILOT_NAME,
	FLIGHT_STATUS
) WITH ROW ACCESS POLICY AIRLINE_DWH.MART.AIRPORT_RLS ON (AIRPORT_CONTINENT)
 as
SELECT
    F.FLIGHT_FACT_KEY,
    F.PASSENGER_COUNT,

    -- Passenger
    P.PASSENGER_ID,
    P.FIRST_NAME,
    P.LAST_NAME,
    P.GENDER,
    P.AGE,
    P.NATIONALITY,

    -- Airport
    A.AIRPORT_NAME,
    A.AIRPORT_COUNTRY_CODE,
    A.COUNTRY_NAME,
    A.AIRPORT_CONTINENT,
    A.CONTINENTS,
    A.ARRIVAL_AIRPORT,

    -- Date
    D.FULL_DATE,
    D.YEAR,
    D.QUARTER,
    D.MONTH,
    D.MONTH_NAME,

    -- Pilot
    PL.PILOT_NAME,

    -- Flight status
    FS.FLIGHT_STATUS

FROM AIRLINE_DWH.MART.FACT_FLIGHTS F

LEFT JOIN AIRLINE_DWH.MART.DIM_PASSENGER P
    ON F.PASSENGER_KEY = P.PASSENGER_KEY

LEFT JOIN AIRLINE_DWH.MART.DIM_AIRPORT A
    ON F.AIRPORT_KEY = A.AIRPORT_KEY

LEFT JOIN AIRLINE_DWH.MART.DIM_DATE D
    ON F.DATE_KEY = D.DATE_KEY

LEFT JOIN AIRLINE_DWH.MART.DIM_PILOT PL
    ON F.PILOT_KEY = PL.PILOT_KEY

LEFT JOIN AIRLINE_DWH.MART.DIM_FLIGHT_STATUS FS
    ON F.FLIGHT_STATUS_KEY = FS.FLIGHT_STATUS_KEY;
CREATE OR REPLACE PROCEDURE "LOAD_DIM_AIRPORT"()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    rows_inserted NUMBER DEFAULT 0;

BEGIN

    MERGE INTO AIRLINE_DWH.MART.DIM_AIRPORT AS target
    USING (
        SELECT DISTINCT
            airport_name,
            airport_country_code,
            country_name,
            airport_continent,
            continents,
            arrival_airport
        FROM AIRLINE_DWH.STAGING.STG_AIRLINE_DELTA
    ) AS source
    ON  target.airport_name = source.airport_name
    AND target.airport_country_code = source.airport_country_code
    AND target.country_name = source.country_name
    AND target.airport_continent = source.airport_continent
    AND target.continents = source.continents
    AND target.arrival_airport = source.arrival_airport

    WHEN NOT MATCHED THEN
        INSERT (
            airport_name,
            airport_country_code,
            country_name,
            airport_continent,
            continents,
            arrival_airport
        )
        VALUES (
            source.airport_name,
            source.airport_country_code,
            source.country_name,
            source.airport_continent,
            source.continents,
            source.arrival_airport
        );

    -- Get the number of inserted rows
    rows_inserted := SQLROWCOUNT;

    -- Save execution results
    INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
        PROCEDURE_NAME,
        INSERTED_ROWS,
        UPDATED_ROWS,
        DELETED_ROWS,
        STATUS
    )
    VALUES (
        ''LOAD_DIM_AIRPORT'',
        :rows_inserted,
        0,
        0,
        ''SUCCESS''
    );

    RETURN ''DIM_AIRPORT: inserted '' || rows_inserted || '' rows'';

EXCEPTION
    WHEN OTHER THEN

        INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
            PROCEDURE_NAME,
            INSERTED_ROWS,
            UPDATED_ROWS,
            DELETED_ROWS,
            STATUS,
            ERROR_MESSAGE
        )
        VALUES (
            ''LOAD_DIM_AIRPORT'',
            :rows_inserted,
            0,
            0,
            ''FAILED'',
            SQLERRM
        );

        RAISE;

END;
';
CREATE OR REPLACE PROCEDURE "LOAD_DIM_DATE"()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    rows_inserted NUMBER DEFAULT 0;

BEGIN

    MERGE INTO AIRLINE_DWH.MART.DIM_DATE AS target
    USING (
        SELECT DISTINCT
            TO_NUMBER(TO_CHAR(departure_date, ''YYYYMMDD'')) AS date_key,
            YEAR(departure_date) AS year,
            QUARTER(departure_date) AS quarter,
            MONTH(departure_date) AS month,
            MONTHNAME(departure_date) AS month_name,
            DAY(departure_date) AS day,
            DAYOFWEEK(departure_date) AS day_of_week,
            DAYNAME(departure_date) AS day_name
        FROM AIRLINE_DWH.STAGING.STG_AIRLINE_DELTA
        WHERE departure_date IS NOT NULL
    ) AS source
    ON target.date_key = source.date_key

    WHEN NOT MATCHED THEN
        INSERT (
            date_key,
            year,
            quarter,
            month,
            month_name,
            day,
            day_of_week,
            day_name
        )
        VALUES (
            source.date_key,
            source.year,
            source.quarter,
            source.month,
            source.month_name,
            source.day,
            source.day_of_week,
            source.day_name
        );

    -- Get the number of inserted rows
    rows_inserted := SQLROWCOUNT;

    -- Save execution results
    INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
        PROCEDURE_NAME,
        INSERTED_ROWS,
        UPDATED_ROWS,
        DELETED_ROWS,
        STATUS
    )
    VALUES (
        ''LOAD_DIM_DATE'',
        :rows_inserted,
        0,
        0,
        ''SUCCESS''
    );

    RETURN ''DIM_DATE: inserted '' || rows_inserted || '' rows'';

EXCEPTION
    WHEN OTHER THEN

        INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
            PROCEDURE_NAME,
            INSERTED_ROWS,
            UPDATED_ROWS,
            DELETED_ROWS,
            STATUS,
            ERROR_MESSAGE
        )
        VALUES (
            ''LOAD_DIM_DATE'',
            :rows_inserted,
            0,
            0,
            ''FAILED'',
            SQLERRM
        );

        RAISE;

END;
';
CREATE OR REPLACE PROCEDURE "LOAD_DIM_FLIGHT_STATUS"()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    rows_inserted NUMBER DEFAULT 0;

BEGIN

    MERGE INTO AIRLINE_DWH.MART.DIM_FLIGHT_STATUS AS target
    USING (
        SELECT DISTINCT
            flight_status
        FROM AIRLINE_DWH.STAGING.STG_AIRLINE_DELTA
        WHERE flight_status IS NOT NULL
    ) AS source
    ON target.flight_status = source.flight_status

    WHEN NOT MATCHED THEN
        INSERT (flight_status)
        VALUES (source.flight_status);

    -- Get the number of inserted rows
    rows_inserted := SQLROWCOUNT;

    -- Save execution results
    INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
        PROCEDURE_NAME,
        INSERTED_ROWS,
        UPDATED_ROWS,
        DELETED_ROWS,
        STATUS
    )
    VALUES (
        ''LOAD_DIM_FLIGHT_STATUS'',
        :rows_inserted,
        0,
        0,
        ''SUCCESS''
    );

    RETURN ''DIM_FLIGHT_STATUS: inserted '' || rows_inserted || '' rows'';

EXCEPTION
    WHEN OTHER THEN

        INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
            PROCEDURE_NAME,
            INSERTED_ROWS,
            UPDATED_ROWS,
            DELETED_ROWS,
            STATUS,
            ERROR_MESSAGE
        )
        VALUES (
            ''LOAD_DIM_FLIGHT_STATUS'',
            :rows_inserted,
            0,
            0,
            ''FAILED'',
            SQLERRM
        );

        RAISE;

END;
';
CREATE OR REPLACE PROCEDURE "LOAD_DIM_PASSENGER"()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    rows_inserted NUMBER DEFAULT 0;

BEGIN

    MERGE INTO AIRLINE_DWH.MART.DIM_PASSENGER AS target
    USING (
        SELECT DISTINCT
            passenger_id,
            first_name,
            last_name,
            gender,
            age,
            nationality
        FROM AIRLINE_DWH.STAGING.STG_AIRLINE_DELTA
    ) AS source
    ON target.passenger_id = source.passenger_id

    WHEN NOT MATCHED THEN
        INSERT (
            passenger_id,
            first_name,
            last_name,
            gender,
            age,
            nationality
        )
        VALUES (
            source.passenger_id,
            source.first_name,
            source.last_name,
            source.gender,
            source.age,
            source.nationality
        );

    -- Get the number of inserted rows
    rows_inserted := SQLROWCOUNT;

    -- Save execution results
    INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
        PROCEDURE_NAME,
        INSERTED_ROWS,
        UPDATED_ROWS,
        DELETED_ROWS,
        STATUS
    )
    VALUES (
        ''LOAD_DIM_PASSENGER'',
        :rows_inserted,
        0,
        0,
        ''SUCCESS''
    );

    RETURN ''DIM_PASSENGER: inserted '' || rows_inserted || '' rows'';

EXCEPTION
    WHEN OTHER THEN

        INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
            PROCEDURE_NAME,
            INSERTED_ROWS,
            UPDATED_ROWS,
            DELETED_ROWS,
            STATUS,
            ERROR_MESSAGE
        )
        VALUES (
            ''LOAD_DIM_PASSENGER'',
            :rows_inserted,
            0,
            0,
            ''FAILED'',
            SQLERRM
        );

        RAISE;

END;
';
CREATE OR REPLACE PROCEDURE "LOAD_DIM_PILOT"()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    rows_inserted NUMBER DEFAULT 0;

BEGIN

    MERGE INTO AIRLINE_DWH.MART.DIM_PILOT AS target
    USING (
        SELECT DISTINCT
            pilot_name
        FROM AIRLINE_DWH.STAGING.STG_AIRLINE_DELTA
        WHERE pilot_name IS NOT NULL
    ) AS source
    ON target.pilot_name = source.pilot_name

    WHEN NOT MATCHED THEN
        INSERT (pilot_name)
        VALUES (source.pilot_name);

    -- Get the number of inserted rows
    rows_inserted := SQLROWCOUNT;

    -- Save execution results
    INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
        PROCEDURE_NAME,
        INSERTED_ROWS,
        UPDATED_ROWS,
        DELETED_ROWS,
        STATUS
    )
    VALUES (
        ''LOAD_DIM_PILOT'',
        :rows_inserted,
        0,
        0,
        ''SUCCESS''
    );

    RETURN ''DIM_PILOT: inserted '' || rows_inserted || '' rows'';

EXCEPTION
    WHEN OTHER THEN

        INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
            PROCEDURE_NAME,
            INSERTED_ROWS,
            UPDATED_ROWS,
            DELETED_ROWS,
            STATUS,
            ERROR_MESSAGE
        )
        VALUES (
            ''LOAD_DIM_PILOT'',
            :rows_inserted,
            0,
            0,
            ''FAILED'',
            SQLERRM
        );

        RAISE;

END;
';
CREATE OR REPLACE PROCEDURE "LOAD_FACT_FLIGHTS"()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    rows_inserted NUMBER DEFAULT 0;

BEGIN

    MERGE INTO AIRLINE_DWH.MART.FACT_FLIGHTS AS target
    USING (
        SELECT DISTINCT
            p.passenger_key,
            a.airport_key,
            d.date_key,
            pl.pilot_key,
            fs.flight_status_key
        FROM AIRLINE_DWH.STAGING.STG_AIRLINE_DELTA AS s

        JOIN AIRLINE_DWH.MART.DIM_PASSENGER AS p
            ON s.passenger_id = p.passenger_id

        JOIN AIRLINE_DWH.MART.DIM_AIRPORT AS a
            ON s.airport_name = a.airport_name
            AND s.airport_country_code = a.airport_country_code
            AND s.country_name = a.country_name
            AND s.airport_continent = a.airport_continent
            AND s.continents = a.continents
            AND s.arrival_airport = a.arrival_airport

        JOIN AIRLINE_DWH.MART.DIM_DATE AS d
            ON TO_NUMBER(TO_CHAR(s.departure_date, ''YYYYMMDD'')) = d.date_key

        JOIN AIRLINE_DWH.MART.DIM_PILOT AS pl
            ON s.pilot_name = pl.pilot_name

        JOIN AIRLINE_DWH.MART.DIM_FLIGHT_STATUS AS fs
            ON s.flight_status = fs.flight_status
    ) AS source

    ON target.passenger_key = source.passenger_key

    WHEN NOT MATCHED THEN
        INSERT (
            passenger_key,
            airport_key,
            date_key,
            pilot_key,
            flight_status_key
        )
        VALUES (
            source.passenger_key,
            source.airport_key,
            source.date_key,
            source.pilot_key,
            source.flight_status_key
        );

    -- Get the number of inserted rows
    rows_inserted := SQLROWCOUNT;

    -- Save execution results
    INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
        PROCEDURE_NAME,
        INSERTED_ROWS,
        UPDATED_ROWS,
        DELETED_ROWS,
        STATUS
    )
    VALUES (
        ''LOAD_FACT_FLIGHTS'',
        :rows_inserted,
        0,
        0,
        ''SUCCESS''
    );

    RETURN ''FACT_FLIGHTS: inserted '' || rows_inserted || '' rows'';

EXCEPTION
    WHEN OTHER THEN

        INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
            PROCEDURE_NAME,
            INSERTED_ROWS,
            UPDATED_ROWS,
            DELETED_ROWS,
            STATUS,
            ERROR_MESSAGE
        )
        VALUES (
            ''LOAD_FACT_FLIGHTS'',
            :rows_inserted,
            0,
            0,
            ''FAILED'',
            SQLERRM
        );

        RAISE;

END;
';
create or replace row access policy AIRPORT_RLS as (AIRPORT_CONTINENT VARCHAR) 
returns BOOLEAN ->
EXISTS (
        SELECT 1
        FROM AIRLINE_DWH.MART.USER_REGION_ACCESS AS ACCESS
        WHERE ACCESS.USER_NAME = CURRENT_USER()
          AND ACCESS.AIRPORT_CONTINENT = AIRPORT_CONTINENT
    )
;
create or replace schema PUBLIC;

create or replace schema RAW;

create or replace TABLE RAW_AIRLINE_DATA (
	PASSENGER_ID VARCHAR(16777216),
	FIRST_NAME VARCHAR(16777216),
	LAST_NAME VARCHAR(16777216),
	GENDER VARCHAR(16777216),
	AGE VARCHAR(16777216),
	NATIONALITY VARCHAR(16777216),
	AIRPORT_NAME VARCHAR(16777216),
	AIRPORT_COUNTRY_CODE VARCHAR(16777216),
	COUNTRY_NAME VARCHAR(16777216),
	AIRPORT_CONTINENT VARCHAR(16777216),
	CONTINENTS VARCHAR(16777216),
	DEPARTURE_DATE VARCHAR(16777216),
	ARRIVAL_AIRPORT VARCHAR(16777216),
	PILOT_NAME VARCHAR(16777216),
	FLIGHT_STATUS VARCHAR(16777216),
	TICKET_TYPE VARCHAR(16777216),
	PASSENGER_STATUS VARCHAR(16777216)
);
create or replace TRANSIENT TABLE RAW_AIRLINE_DATA_TEMP (
	PASSENGER_ID VARCHAR(16777216),
	FIRST_NAME VARCHAR(16777216),
	LAST_NAME VARCHAR(16777216),
	GENDER VARCHAR(16777216),
	AGE VARCHAR(16777216),
	NATIONALITY VARCHAR(16777216),
	AIRPORT_NAME VARCHAR(16777216),
	AIRPORT_COUNTRY_CODE VARCHAR(16777216),
	COUNTRY_NAME VARCHAR(16777216),
	AIRPORT_CONTINENT VARCHAR(16777216),
	CONTINENTS VARCHAR(16777216),
	DEPARTURE_DATE VARCHAR(16777216),
	ARRIVAL_AIRPORT VARCHAR(16777216),
	PILOT_NAME VARCHAR(16777216),
	FLIGHT_STATUS VARCHAR(16777216),
	TICKET_TYPE VARCHAR(16777216),
	PASSENGER_STATUS VARCHAR(16777216)
);
CREATE OR REPLACE FILE FORMAT AIRLINE_CSV_FORMAT
	SKIP_HEADER = 1
	FIELD_OPTIONALLY_ENCLOSED_BY = '\"'
	NULL_IF = ('NULL', 'null', '')
;
CREATE OR REPLACE PROCEDURE "LOAD_RAW_AIRLINE_DATA"()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    inserted_rows NUMBER DEFAULT 0;
    updated_rows NUMBER DEFAULT 0;

BEGIN

    -- Clear intermediate table
    TRUNCATE TABLE AIRLINE_DWH.RAW.RAW_AIRLINE_DATA_TEMP;

    -- Load CSV files into intermediate table
    COPY INTO AIRLINE_DWH.RAW.RAW_AIRLINE_DATA_TEMP
    FROM (
        SELECT
            $2, $3, $4, $5, $6, $7, $8, $9,
            $10, $11, $12, $13, $14, $15, $16,
            $17, $18
        FROM @AIRLINE_DWH.RAW.AIRLINE_STAGE
        (FILE_FORMAT => ''AIRLINE_DWH.RAW.AIRLINE_CSV_FORMAT'')
    )
    ON_ERROR = ''ABORT_STATEMENT'';

    -- Insert only new passengers into RAW
    MERGE INTO AIRLINE_DWH.RAW.RAW_AIRLINE_DATA AS target
    USING AIRLINE_DWH.RAW.RAW_AIRLINE_DATA_TEMP AS source
        ON target.PASSENGER_ID = source.PASSENGER_ID

    WHEN NOT MATCHED THEN
        INSERT (
            PASSENGER_ID,
            FIRST_NAME,
            LAST_NAME,
            GENDER,
            AGE,
            NATIONALITY,
            AIRPORT_NAME,
            AIRPORT_COUNTRY_CODE,
            COUNTRY_NAME,
            AIRPORT_CONTINENT,
            CONTINENTS,
            DEPARTURE_DATE,
            ARRIVAL_AIRPORT,
            PILOT_NAME,
            FLIGHT_STATUS,
            TICKET_TYPE,
            PASSENGER_STATUS
        )
        VALUES (
            source.PASSENGER_ID,
            source.FIRST_NAME,
            source.LAST_NAME,
            source.GENDER,
            source.AGE,
            source.NATIONALITY,
            source.AIRPORT_NAME,
            source.AIRPORT_COUNTRY_CODE,
            source.COUNTRY_NAME,
            source.AIRPORT_CONTINENT,
            source.CONTINENTS,
            source.DEPARTURE_DATE,
            source.ARRIVAL_AIRPORT,
            source.PILOT_NAME,
            source.FLIGHT_STATUS,
            source.TICKET_TYPE,
            source.PASSENGER_STATUS
        );

    -- Get the number of inserted rows
    inserted_rows := SQLROWCOUNT;

    -- Save execution results
    INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
        PROCEDURE_NAME,
        INSERTED_ROWS,
        UPDATED_ROWS,
        STATUS
    )
    VALUES (
        ''LOAD_RAW_AIRLINE_DATA'',
        :inserted_rows,
        :updated_rows,
        ''SUCCESS''
    );

    RETURN ''RAW loading completed'';

EXCEPTION
    WHEN OTHER THEN

        -- Log execution failure
        INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
            PROCEDURE_NAME,
            INSERTED_ROWS,
            UPDATED_ROWS,
            STATUS,
            ERROR_MESSAGE
        )
        VALUES (
            ''LOAD_RAW_AIRLINE_DATA'',
            :inserted_rows,
            :updated_rows,
            ''FAILED'',
            SQLERRM
        );

        RAISE;

END;
';
create or replace stream RAW_AIRLINE_STREAM on table RAW_AIRLINE_DATA;
create or replace schema STAGING;

create or replace TABLE STG_AIRLINE_DATA (
	PASSENGER_ID VARCHAR(16777216),
	FIRST_NAME VARCHAR(16777216),
	LAST_NAME VARCHAR(16777216),
	GENDER VARCHAR(16777216),
	AGE NUMBER(38,0),
	NATIONALITY VARCHAR(16777216),
	AIRPORT_NAME VARCHAR(16777216),
	AIRPORT_COUNTRY_CODE VARCHAR(16777216),
	COUNTRY_NAME VARCHAR(16777216),
	AIRPORT_CONTINENT VARCHAR(16777216),
	CONTINENTS VARCHAR(16777216),
	DEPARTURE_DATE DATE,
	ARRIVAL_AIRPORT VARCHAR(16777216),
	PILOT_NAME VARCHAR(16777216),
	FLIGHT_STATUS VARCHAR(16777216),
	TICKET_TYPE VARCHAR(16777216),
	PASSENGER_STATUS VARCHAR(16777216),
	LOADED_AT TIMESTAMP_NTZ(9) DEFAULT CURRENT_TIMESTAMP()
);
create or replace TABLE STG_AIRLINE_DELTA (
	BATCH_ID VARCHAR(16777216),
	PASSENGER_ID VARCHAR(16777216),
	FIRST_NAME VARCHAR(16777216),
	LAST_NAME VARCHAR(16777216),
	GENDER VARCHAR(16777216),
	AGE NUMBER(38,0),
	NATIONALITY VARCHAR(16777216),
	AIRPORT_NAME VARCHAR(16777216),
	AIRPORT_COUNTRY_CODE VARCHAR(16777216),
	COUNTRY_NAME VARCHAR(16777216),
	AIRPORT_CONTINENT VARCHAR(16777216),
	CONTINENTS VARCHAR(16777216),
	DEPARTURE_DATE DATE,
	ARRIVAL_AIRPORT VARCHAR(16777216),
	PILOT_NAME VARCHAR(16777216),
	FLIGHT_STATUS VARCHAR(16777216),
	TICKET_TYPE VARCHAR(16777216),
	PASSENGER_STATUS VARCHAR(16777216),
	LOADED_AT TIMESTAMP_NTZ(9)
);
CREATE OR REPLACE PROCEDURE "CLEAR_DELTA"()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    rows_deleted NUMBER DEFAULT 0;

BEGIN

    DELETE FROM AIRLINE_DWH.STAGING.STG_AIRLINE_DELTA;

    -- Get the number of deleted rows
    rows_deleted := SQLROWCOUNT;

    -- Save execution results
    INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
        PROCEDURE_NAME,
        INSERTED_ROWS,
        UPDATED_ROWS,
        DELETED_ROWS,
        STATUS
    )
    VALUES (
        ''CLEAR_DELTA'',
        0,
        0,
        :rows_deleted,
        ''SUCCESS''
    );

    RETURN ''DELTA cleared. Rows deleted: '' || rows_deleted;

EXCEPTION
    WHEN OTHER THEN

        INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
            PROCEDURE_NAME,
            INSERTED_ROWS,
            UPDATED_ROWS,
            DELETED_ROWS,
            STATUS,
            ERROR_MESSAGE
        )
        VALUES (
            ''CLEAR_DELTA'',
            0,
            0,
            :rows_deleted,
            ''FAILED'',
            SQLERRM
        );

        RAISE;

END;
';
CREATE OR REPLACE PROCEDURE "LOAD_DELTA_FROM_STREAM"()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    rows_loaded NUMBER DEFAULT 0;

BEGIN

    INSERT INTO AIRLINE_DWH.STAGING.STG_AIRLINE_DELTA (
        passenger_id,
        first_name,
        last_name,
        gender,
        age,
        nationality,
        airport_name,
        airport_country_code,
        country_name,
        airport_continent,
        continents,
        departure_date,
        arrival_airport,
        pilot_name,
        flight_status,
        ticket_type,
        passenger_status
    )
    SELECT
        passenger_id,
        first_name,
        last_name,
        gender,
        age,
        nationality,
        airport_name,
        airport_country_code,
        country_name,
        airport_continent,
        continents,
        departure_date,
        arrival_airport,
        pilot_name,
        flight_status,
        ticket_type,
        passenger_status
    FROM AIRLINE_DWH.STAGING.STG_AIRLINE_STREAM
    WHERE METADATA$ACTION = ''INSERT'';

    -- Get the number of inserted rows
    rows_loaded := SQLROWCOUNT;

    -- Save execution results
    INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
        PROCEDURE_NAME,
        INSERTED_ROWS,
        UPDATED_ROWS,
        STATUS
    )
    VALUES (
        ''LOAD_DELTA_FROM_STREAM'',
        :rows_loaded,
        0,
        ''SUCCESS''
    );

    RETURN ''Rows copied into DELTA: '' || rows_loaded;

EXCEPTION
    WHEN OTHER THEN

        INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
            PROCEDURE_NAME,
            INSERTED_ROWS,
            UPDATED_ROWS,
            STATUS,
            ERROR_MESSAGE
        )
        VALUES (
            ''LOAD_DELTA_FROM_STREAM'',
            :rows_loaded,
            0,
            ''FAILED'',
            SQLERRM
        );

        RAISE;

END;
';
CREATE OR REPLACE PROCEDURE "LOAD_STAGING_FROM_STREAM"()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    rows_loaded NUMBER DEFAULT 0;

BEGIN

    INSERT INTO AIRLINE_DWH.STAGING.STG_AIRLINE_DATA (
        passenger_id,
        first_name,
        last_name,
        gender,
        age,
        nationality,
        airport_name,
        airport_country_code,
        country_name,
        airport_continent,
        continents,
        departure_date,
        arrival_airport,
        pilot_name,
        flight_status,
        ticket_type,
        passenger_status
    )
    SELECT
        TRIM(passenger_id),
        TRIM(first_name),
        TRIM(last_name),
        TRIM(gender),
        TRY_TO_NUMBER(age),
        TRIM(nationality),
        TRIM(airport_name),
        TRIM(airport_country_code),
        TRIM(country_name),
        TRIM(airport_continent),
        TRIM(continents),
        TRY_TO_DATE(departure_date, ''MM/DD/YYYY''),
        TRIM(arrival_airport),
        TRIM(pilot_name),
        TRIM(flight_status),
        TRIM(ticket_type),
        TRIM(passenger_status)
    FROM AIRLINE_DWH.RAW.RAW_AIRLINE_STREAM;

    -- Get the number of inserted rows
    rows_loaded := SQLROWCOUNT;

    -- Save execution results
    INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
        PROCEDURE_NAME,
        INSERTED_ROWS,
        UPDATED_ROWS,
        STATUS
    )
    VALUES (
        ''LOAD_STAGING_FROM_STREAM'',
        :rows_loaded,
        0,
        ''SUCCESS''
    );

    RETURN ''Rows loaded into STAGING: '' || rows_loaded;

EXCEPTION
    WHEN OTHER THEN

        INSERT INTO AIRLINE_DWH.MART.ETL_AUDIT_LOG (
            PROCEDURE_NAME,
            INSERTED_ROWS,
            UPDATED_ROWS,
            STATUS,
            ERROR_MESSAGE
        )
        VALUES (
            ''LOAD_STAGING_FROM_STREAM'',
            :rows_loaded,
            0,
            ''FAILED'',
            SQLERRM
        );

        RAISE;

END;
';
create or replace stream STG_AIRLINE_STREAM on table STG_AIRLINE_DATA;
