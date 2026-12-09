-- DML queries

-- Insert a test passenger
INSERT INTO AIRLINE_DWH.MART.DIM_PASSENGER (
    PASSENGER_ID,
    FIRST_NAME,
    LAST_NAME,
    GENDER,
    AGE,
    NATIONALITY
)
VALUES (
    'TT_TEST_002',
    'Test',
    'Passenger',
    'Unknown',
    25,
    'Test Country'
);

-- View the table before the INSERT
SELECT *
FROM AIRLINE_DWH.MART.DIM_PASSENGER
AT (OFFSET => -60)
WHERE PASSENGER_ID = 'TT_TEST_002';


-- Delete the test passenger
DELETE FROM AIRLINE_DWH.MART.DIM_PASSENGER
WHERE PASSENGER_ID = 'TT_TEST_002';

-- View the deleted passenger using Time Travel
SELECT *
FROM AIRLINE_DWH.MART.DIM_PASSENGER
AT (OFFSET => -60 )
WHERE PASSENGER_ID = 'TT_TEST_002';
