/*
===============================================================================
PROJECT: Airline Flight Delay and Operations Analysis
DATABASE: MySQL 8.0+
SOURCE TABLE: air
SCHEMA: airline_analysis

PURPOSE
-------
Analyse airline operations, delays, cancellations, airport performance, delay
causes, monthly trends, and airline-level performance using SQL.

HOW TO USE
----------
1. Import your airline dataset into MySQL.
2. Confirm the database and table names match the script:
      Database: airline_analysis
      Table:    air
3. Review the column names in the DATASET NOTES section below.
4. Run each numbered query separately or execute the full script.

IMPORTANT DATA NOTES
-------------------
- This script assumes one row in `air` represents one flight record.
- COUNT(*) is therefore used for flight-record counts. If your table contains
  duplicate records, clean or deduplicate them before interpreting totals.
- Flight_Number is not necessarily a globally unique flight identifier; the
  same flight number can operate on different dates.
- Positive ArrDelay / DepDelay values represent delays in minutes.
- Cancelled is assumed to be 1 for cancelled and 0 for not cancelled.
- Delay-cause columns are assumed to contain delay minutes and may be NULL.
- Average delay calculations exclude NULL values automatically in MySQL.
- Some questions use Airline_Name, while the source data may also contain
  Reporting_Airline. Use the field that is consistently populated in your
  imported dataset.

DATASET COLUMNS USED
--------------------
Airline_Name, Reporting_Airline, Flight_Number, FlightDate, Month,
DayOfWeek, Origin, Dest, ArrDelay, DepDelay, Cancelled, DelayCategory,
CarrierDelay, WeatherDelay, NASDelay, SecurityDelay, LateAircraftDelay

===============================================================================
*/

USE airline_analysis;

-- Optional: inspect the imported table and sample records.
-- DESCRIBE air;
-- SELECT * FROM air LIMIT 10;


/* ============================================================================
   SECTION 1 — DATA OVERVIEW AND BASIC EXPLORATION
   ============================================================================ */

-- 01. Display a sample of flight records.
SELECT *
FROM air
LIMIT 20;

-- 02. Count the total number of flight records.
SELECT COUNT(*) AS total_flight_records
FROM air;

-- 03. Count the number of distinct airlines.
SELECT COUNT(DISTINCT Airline_Name) AS unique_airlines
FROM air;

-- 04. Display all unique airline names.
SELECT DISTINCT Airline_Name
FROM air
WHERE Airline_Name IS NOT NULL
ORDER BY Airline_Name;

-- 05. Count the number of flight records operated by each airline.
SELECT
    Airline_Name,
    COUNT(*) AS flights_operated
FROM air
GROUP BY Airline_Name
ORDER BY flights_operated DESC;

-- 06. Display cancelled flight records.
SELECT
    Airline_Name,
    Flight_Number,
    FlightDate,
    Origin,
    Dest,
    Cancelled
FROM air
WHERE Cancelled = 1;


/* ============================================================================
   SECTION 2 — FLIGHT DELAY ANALYSIS
   ============================================================================ */

-- 07. Find flights with arrival delays greater than 60 minutes.
SELECT
    Airline_Name,
    Flight_Number,
    FlightDate,
    ArrDelay
FROM air
WHERE ArrDelay > 60
ORDER BY ArrDelay DESC;

-- 08. Find flights with departure delays greater than 30 minutes.
SELECT
    Airline_Name,
    Flight_Number,
    FlightDate,
    DepDelay
FROM air
WHERE DepDelay > 30
ORDER BY DepDelay DESC;

-- 09. Find flights that were delayed but not cancelled.
SELECT
    Airline_Name,
    Flight_Number,
    FlightDate,
    ArrDelay,
    DepDelay
FROM air
WHERE Cancelled = 0
  AND (ArrDelay > 0 OR DepDelay > 0);

-- 10. Display the 20 flight records with the highest arrival delays.
SELECT
    Airline_Name,
    Flight_Number,
    FlightDate,
    Origin,
    Dest,
    ArrDelay
FROM air
WHERE ArrDelay IS NOT NULL
ORDER BY ArrDelay DESC
LIMIT 20;

-- 11. Calculate the overall average arrival and departure delays.
SELECT
    ROUND(AVG(ArrDelay), 2) AS average_arrival_delay_minutes,
    ROUND(AVG(DepDelay), 2) AS average_departure_delay_minutes
FROM air;

-- 12. Calculate average arrival and departure delays for each airline.
SELECT
    Airline_Name,
    COUNT(*) AS total_flights,
    ROUND(AVG(ArrDelay), 2) AS average_arrival_delay,
    ROUND(AVG(DepDelay), 2) AS average_departure_delay
FROM air
GROUP BY Airline_Name
ORDER BY average_arrival_delay DESC;

-- 13. Find airlines with an average arrival delay greater than 30 minutes.
SELECT
    Airline_Name,
    ROUND(AVG(ArrDelay), 2) AS average_arrival_delay
FROM air
GROUP BY Airline_Name
HAVING AVG(ArrDelay) > 30
ORDER BY average_arrival_delay DESC;

-- 14. Calculate the average arrival delay for each day of the week.
SELECT
    DayOfWeek,
    ROUND(AVG(ArrDelay), 2) AS average_arrival_delay
FROM air
GROUP BY DayOfWeek
ORDER BY DayOfWeek;

-- 15. Calculate the average arrival delay for each month.
SELECT
    Month,
    ROUND(AVG(ArrDelay), 2) AS average_arrival_delay
FROM air
GROUP BY Month
ORDER BY Month;

-- 16. Identify the month with the highest total arrival-delay minutes.
SELECT
    Month,
    SUM(ArrDelay) AS total_arrival_delay_minutes,
    RANK() OVER (ORDER BY SUM(ArrDelay) DESC) AS delay_rank
FROM air
GROUP BY Month
ORDER BY delay_rank;


/* ============================================================================
   SECTION 3 — AIRLINE PERFORMANCE AND RANKING
   ============================================================================ */

-- 17. Rank airlines by average arrival delay, highest to lowest.
SELECT
    Airline_Name,
    ROUND(AVG(ArrDelay), 2) AS average_arrival_delay,
    RANK() OVER (ORDER BY AVG(ArrDelay) DESC) AS delay_rank
FROM air
GROUP BY Airline_Name
ORDER BY delay_rank;

-- 18. Rank airlines by average arrival delay, lowest to highest.
SELECT
    Airline_Name,
    ROUND(AVG(ArrDelay), 2) AS average_arrival_delay,
    RANK() OVER (ORDER BY AVG(ArrDelay) ASC) AS performance_rank
FROM air
GROUP BY Airline_Name
ORDER BY performance_rank;

-- 19. Find the top three airlines with the lowest average departure delay.
WITH airline_departure AS (
    SELECT
        Airline_Name,
        AVG(DepDelay) AS average_departure_delay
    FROM air
    GROUP BY Airline_Name
),
ranked_airlines AS (
    SELECT
        Airline_Name,
        average_departure_delay,
        DENSE_RANK() OVER (ORDER BY average_departure_delay ASC) AS airline_rank
    FROM airline_departure
)
SELECT
    Airline_Name,
    ROUND(average_departure_delay, 2) AS average_departure_delay,
    airline_rank
FROM ranked_airlines
WHERE airline_rank <= 3
ORDER BY airline_rank, Airline_Name;

-- 20. Find the airline with the highest average arrival delay in each month.
WITH monthly_airline_delay AS (
    SELECT
        Month,
        Airline_Name,
        AVG(ArrDelay) AS average_arrival_delay
    FROM air
    GROUP BY Month, Airline_Name
),
ranked_monthly_airlines AS (
    SELECT
        Month,
        Airline_Name,
        average_arrival_delay,
        ROW_NUMBER() OVER (
            PARTITION BY Month
            ORDER BY average_arrival_delay DESC
        ) AS row_num
    FROM monthly_airline_delay
)
SELECT
    Month,
    Airline_Name,
    ROUND(average_arrival_delay, 2) AS average_arrival_delay
FROM ranked_monthly_airlines
WHERE row_num = 1
ORDER BY Month;

-- 21. Calculate each airline's percentage contribution to total flights.
SELECT
    Airline_Name,
    COUNT(*) AS total_flights,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS flight_percentage
FROM air
GROUP BY Airline_Name
ORDER BY flight_percentage DESC;

-- 22. Calculate the cancellation rate for each airline.
SELECT
    Airline_Name,
    COUNT(*) AS total_flights,
    SUM(CASE WHEN Cancelled = 1 THEN 1 ELSE 0 END) AS cancelled_flights,
    ROUND(
        100.0 * SUM(CASE WHEN Cancelled = 1 THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS cancellation_rate_pct
FROM air
GROUP BY Airline_Name
ORDER BY cancellation_rate_pct DESC;


/* ============================================================================
   SECTION 4 — AIRPORT ANALYSIS
   ============================================================================ */

-- 23. Find the busiest origin airports based on flight-record count.
SELECT
    Origin,
    COUNT(*) AS departing_flights,
    RANK() OVER (ORDER BY COUNT(*) DESC) AS airport_rank
FROM air
GROUP BY Origin
ORDER BY departing_flights DESC
LIMIT 10;

-- 24. Find the origin airports with the highest average departure delay.
SELECT
    Origin,
    COUNT(*) AS total_flights,
    ROUND(AVG(DepDelay), 2) AS average_departure_delay,
    RANK() OVER (ORDER BY AVG(DepDelay) DESC) AS delay_rank
FROM air
GROUP BY Origin
ORDER BY delay_rank
LIMIT 10;

-- 25. Find the destinations with the highest average arrival delay.
SELECT
    Dest,
    COUNT(*) AS arriving_flights,
    ROUND(AVG(ArrDelay), 2) AS average_arrival_delay,
    RANK() OVER (ORDER BY AVG(ArrDelay) DESC) AS delay_rank
FROM air
GROUP BY Dest
ORDER BY delay_rank
LIMIT 10;

-- 26. Compare each origin airport's average arrival delay with the overall
--     average arrival delay across all flight records.
SELECT
    Origin,
    ROUND(AVG(ArrDelay), 2) AS airport_average_arrival_delay,
    ROUND(AVG(AVG(ArrDelay)) OVER (), 2) AS average_of_airport_averages,
    ROUND(
        AVG(ArrDelay) - AVG(AVG(ArrDelay)) OVER (),
        2
    ) AS difference_from_average
FROM air
GROUP BY Origin
ORDER BY difference_from_average DESC;

-- 27. Find the five origin airports with the highest cancellation rates.
WITH airport_cancellations AS (
    SELECT
        Origin,
        COUNT(*) AS total_flights,
        SUM(CASE WHEN Cancelled = 1 THEN 1 ELSE 0 END) AS cancelled_flights,
        100.0 * SUM(CASE WHEN Cancelled = 1 THEN 1 ELSE 0 END) / COUNT(*) AS cancellation_rate
    FROM air
    GROUP BY Origin
)
SELECT
    Origin,
    total_flights,
    cancelled_flights,
    ROUND(cancellation_rate, 2) AS cancellation_rate_pct,
    RANK() OVER (ORDER BY cancellation_rate DESC) AS cancellation_rank
FROM airport_cancellations
ORDER BY cancellation_rate DESC
LIMIT 5;


/* ============================================================================
   SECTION 5 — CANCELLATIONS AND DELAY CAUSES
   ============================================================================ */

-- 28. Calculate the overall cancellation percentage.
SELECT
    SUM(CASE WHEN Cancelled = 1 THEN 1 ELSE 0 END) AS cancelled_flights,
    COUNT(*) AS total_flights,
    ROUND(
        100.0 * SUM(CASE WHEN Cancelled = 1 THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS cancellation_percentage
FROM air;

-- 29. Count the number of flights affected by each delay cause.
SELECT 'Carrier Delay' AS delay_cause,
       COUNT(CASE WHEN CarrierDelay > 0 THEN 1 END) AS affected_flights
FROM air
UNION ALL
SELECT 'Weather Delay',
       COUNT(CASE WHEN WeatherDelay > 0 THEN 1 END)
FROM air
UNION ALL
SELECT 'NAS Delay',
       COUNT(CASE WHEN NASDelay > 0 THEN 1 END)
FROM air
UNION ALL
SELECT 'Security Delay',
       COUNT(CASE WHEN SecurityDelay > 0 THEN 1 END)
FROM air
UNION ALL
SELECT 'Late Aircraft Delay',
       COUNT(CASE WHEN LateAircraftDelay > 0 THEN 1 END)
FROM air
ORDER BY affected_flights DESC;

-- 30. Calculate total delay minutes for each delay cause.
WITH delay_causes AS (
    SELECT 'Carrier Delay' AS delay_cause, SUM(CarrierDelay) AS total_delay_minutes
    FROM air
    UNION ALL
    SELECT 'Weather Delay', SUM(WeatherDelay)
    FROM air
    UNION ALL
    SELECT 'NAS Delay', SUM(NASDelay)
    FROM air
    UNION ALL
    SELECT 'Security Delay', SUM(SecurityDelay)
    FROM air
    UNION ALL
    SELECT 'Late Aircraft Delay', SUM(LateAircraftDelay)
    FROM air
)
SELECT
    delay_cause,
    COALESCE(total_delay_minutes, 0) AS total_delay_minutes
FROM delay_causes
ORDER BY total_delay_minutes DESC;

-- 31. Calculate each delay cause's percentage contribution to total delay minutes.
WITH delay_causes AS (
    SELECT 'Carrier Delay' AS delay_cause, SUM(CarrierDelay) AS total_delay_minutes
    FROM air
    UNION ALL
    SELECT 'Weather Delay', SUM(WeatherDelay)
    FROM air
    UNION ALL
    SELECT 'NAS Delay', SUM(NASDelay)
    FROM air
    UNION ALL
    SELECT 'Security Delay', SUM(SecurityDelay)
    FROM air
    UNION ALL
    SELECT 'Late Aircraft Delay', SUM(LateAircraftDelay)
    FROM air
)
SELECT
    delay_cause,
    total_delay_minutes,
    ROUND(
        100.0 * total_delay_minutes / NULLIF(SUM(total_delay_minutes) OVER (), 0),
        2
    ) AS percentage_contribution
FROM delay_causes
ORDER BY percentage_contribution DESC;


/* ============================================================================
   SECTION 6 — SUBQUERIES AND ADVANCED FILTERING
   ============================================================================ */

-- 32. Find airlines whose average arrival delay is greater than the overall
--     average arrival delay.
SELECT
    Airline_Name,
    ROUND(AVG(ArrDelay), 2) AS average_arrival_delay
FROM air
GROUP BY Airline_Name
HAVING AVG(ArrDelay) > (SELECT AVG(ArrDelay) FROM air)
ORDER BY average_arrival_delay DESC;

-- 33. Find airlines whose average departure delay is greater than the overall
--     average departure delay.
SELECT
    Airline_Name,
    ROUND(AVG(DepDelay), 2) AS average_departure_delay
FROM air
GROUP BY Airline_Name
HAVING AVG(DepDelay) > (SELECT AVG(DepDelay) FROM air)
ORDER BY average_departure_delay DESC;

-- 34. Find flight records whose arrival delay is greater than the average
--     arrival delay for their own airline (correlated subquery).
SELECT
    a.Airline_Name,
    a.Flight_Number,
    a.FlightDate,
    a.ArrDelay
FROM air AS a
WHERE a.ArrDelay > (
    SELECT AVG(b.ArrDelay)
    FROM air AS b
    WHERE b.Airline_Name = a.Airline_Name
)
ORDER BY a.Airline_Name, a.ArrDelay DESC;

-- 35. Find airlines with an average arrival delay greater than 15 minutes.
SELECT
    Airline_Name,
    ROUND(AVG(ArrDelay), 2) AS average_arrival_delay
FROM air
GROUP BY Airline_Name
HAVING AVG(ArrDelay) > 15
ORDER BY average_arrival_delay DESC;


/* ============================================================================
   SECTION 7 — CTEs, WINDOW FUNCTIONS, AND MONTHLY TRENDS
   ============================================================================ */

-- 36. Calculate monthly flight counts and rank months from busiest to quietest.
WITH monthly_flights AS (
    SELECT
        Month,
        COUNT(*) AS flight_count
    FROM air
    GROUP BY Month
)
SELECT
    Month,
    flight_count,
    RANK() OVER (ORDER BY flight_count DESC) AS month_rank
FROM monthly_flights
ORDER BY Month;

-- 37. Compare each month's average arrival delay with the previous month.
--     This assumes the dataset covers one calendar year and Month is 1–12.
WITH monthly_delay AS (
    SELECT
        Month,
        AVG(ArrDelay) AS average_arrival_delay
    FROM air
    GROUP BY Month
),
month_comparison AS (
    SELECT
        Month,
        average_arrival_delay,
        LAG(average_arrival_delay) OVER (ORDER BY Month) AS previous_month_delay
    FROM monthly_delay
)
SELECT
    Month,
    ROUND(average_arrival_delay, 2) AS average_arrival_delay,
    ROUND(previous_month_delay, 2) AS previous_month_delay,
    ROUND(average_arrival_delay - previous_month_delay, 2) AS change_from_previous_month
FROM month_comparison
ORDER BY Month;

-- 38. Calculate a running total of flight records throughout the year.
WITH monthly_flights AS (
    SELECT
        Month,
        COUNT(*) AS total_flights
    FROM air
    GROUP BY Month
)
SELECT
    Month,
    total_flights,
    SUM(total_flights) OVER (ORDER BY Month) AS running_total_flights
FROM monthly_flights
ORDER BY Month;

-- 39. Categorise each flight record based on arrival delay.
SELECT
    Flight_Number,
    FlightDate,
    ArrDelay,
    CASE
        WHEN ArrDelay IS NULL THEN 'Unknown'
        WHEN ArrDelay <= 0 THEN 'On Time or Early'
        WHEN ArrDelay BETWEEN 1 AND 15 THEN 'Minor Delay'
        WHEN ArrDelay BETWEEN 16 AND 60 THEN 'Moderate Delay'
        ELSE 'Severe Delay'
    END AS arrival_delay_category
FROM air;

-- 40. Create an airline performance summary using a CTE.
WITH airline_summary AS (
    SELECT
        Airline_Name,
        COUNT(*) AS total_flights,
        AVG(ArrDelay) AS average_arrival_delay,
        AVG(DepDelay) AS average_departure_delay,
        SUM(CASE WHEN Cancelled = 1 THEN 1 ELSE 0 END) AS cancelled_flights
    FROM air
    GROUP BY Airline_Name
)
SELECT
    Airline_Name,
    total_flights,
    ROUND(average_arrival_delay, 2) AS average_arrival_delay,
    ROUND(average_departure_delay, 2) AS average_departure_delay,
    cancelled_flights,
    ROUND(
        100.0 * cancelled_flights / NULLIF(total_flights, 0),
        2
    ) AS cancellation_percentage
FROM airline_summary
ORDER BY average_arrival_delay DESC;


/* ============================================================================
   END OF PROJECT QUERIES
   ============================================================================ */
