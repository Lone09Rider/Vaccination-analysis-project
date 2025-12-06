-- ============================================================================
-- VACCINATION ANALYSIS PROJECT - EASY LEVEL QUERIES
-- ============================================================================
-- Description: SQL queries to answer easy level analysis questions
-- Author: Data Science Team
-- Date: December 2025
-- ============================================================================

USE vaccination_db;

-- ============================================================================
-- QUESTION 1: How do vaccination rates correlate with a decrease in disease incidence?
-- ============================================================================

-- Calculate correlation between vaccination coverage and disease incidence
-- This requires mapping vaccines to the diseases they prevent
SELECT 
    cd.year,
    AVG(cd.coverage) as avg_vaccination_coverage,
    AVG(ir.incidence_rate) as avg_disease_incidence,
    COUNT(DISTINCT cd.country_id) as num_countries
FROM coverage_data cd
JOIN incidence_rate ir ON cd.country_id = ir.country_id AND cd.year = ir.year
GROUP BY cd.year
ORDER BY cd.year;

-- Detailed correlation by vaccine type and related disease
SELECT 
    v.vaccine_name,
    d.disease_name,
    AVG(cd.coverage) as avg_coverage,
    AVG(ir.incidence_rate) as avg_incidence,
    COUNT(*) as data_points
FROM coverage_data cd
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
JOIN countries c ON cd.country_id = c.country_id
JOIN incidence_rate ir ON c.country_id = ir.country_id AND cd.year = ir.year
JOIN diseases d ON ir.disease_id = d.disease_id
WHERE cd.coverage > 0
GROUP BY v.vaccine_name, d.disease_name
ORDER BY avg_coverage DESC;

-- ============================================================================
-- QUESTION 2: What is the drop-off rate between 1st dose and subsequent doses?
-- ============================================================================

-- Calculate dose completion rates from vaccine schedule
SELECT 
    c.country_name,
    c.who_region,
    v.vaccine_name,
    vs.schedule_rounds,
    COUNT(*) as occurrences
FROM vaccine_schedule vs
JOIN countries c ON vs.country_id = c.country_id
JOIN vaccines v ON vs.vaccine_id = v.vaccine_id
WHERE vs.schedule_rounds IS NOT NULL
GROUP BY c.country_name, c.who_region, v.vaccine_name, vs.schedule_rounds
ORDER BY c.country_name, v.vaccine_name, vs.schedule_rounds;

-- Drop-off rate analysis (if dose data available)
SELECT 
    v.vaccine_name,
    vs.year,
    SUM(CASE WHEN vs.schedule_rounds LIKE '%1%' OR vs.schedule_rounds LIKE '%first%' THEN 1 ELSE 0 END) as dose_1_records,
    SUM(CASE WHEN vs.schedule_rounds LIKE '%2%' OR vs.schedule_rounds LIKE '%second%' THEN 1 ELSE 0 END) as dose_2_records,
    SUM(CASE WHEN vs.schedule_rounds LIKE '%3%' OR vs.schedule_rounds LIKE '%third%' THEN 1 ELSE 0 END) as dose_3_records,
    SUM(CASE WHEN vs.schedule_rounds LIKE '%boost%' THEN 1 ELSE 0 END) as booster_records
FROM vaccine_schedule vs
JOIN vaccines v ON vs.vaccine_id = v.vaccine_id
GROUP BY v.vaccine_name, vs.year
ORDER BY vs.year, v.vaccine_name;

-- ============================================================================
-- QUESTION 3: Are vaccination rates different between genders?
-- ============================================================================

-- Note: Gender-specific data would need to be in target population description
SELECT 
    vs.target_pop_description,
    v.vaccine_name,
    COUNT(*) as records,
    AVG(cd.coverage) as avg_coverage
FROM vaccine_schedule vs
JOIN vaccines v ON vs.vaccine_id = v.vaccine_id
LEFT JOIN coverage_data cd ON vs.vaccine_id = cd.vaccine_id 
    AND vs.country_id = cd.country_id 
    AND vs.year = cd.year
WHERE vs.target_pop_description LIKE '%male%' 
   OR vs.target_pop_description LIKE '%female%'
   OR vs.target_pop_description LIKE '%girl%'
   OR vs.target_pop_description LIKE '%boy%'
GROUP BY vs.target_pop_description, v.vaccine_name
ORDER BY v.vaccine_name, vs.target_pop_description;

-- ============================================================================
-- QUESTION 4: How does education level impact vaccination rates?
-- ============================================================================

-- Note: Education level data would typically be in external demographic data
-- This query shows structure if such data were available
-- For now, we can analyze by WHO region as a proxy for socioeconomic factors

SELECT 
    c.who_region,
    AVG(cd.coverage) as avg_coverage,
    MIN(cd.coverage) as min_coverage,
    MAX(cd.coverage) as max_coverage,
    COUNT(DISTINCT c.country_id) as num_countries,
    COUNT(*) as total_records
FROM coverage_data cd
JOIN countries c ON cd.country_id = c.country_id
WHERE cd.coverage > 0
GROUP BY c.who_region
ORDER BY avg_coverage DESC;

-- ============================================================================
-- QUESTION 5: What is the urban vs. rural vaccination rate difference?
-- ============================================================================

-- Analysis based on geographic area from vaccine schedule
SELECT 
    vs.geoarea,
    v.vaccine_name,
    AVG(cd.coverage) as avg_coverage,
    COUNT(*) as records
FROM vaccine_schedule vs
JOIN vaccines v ON vs.vaccine_id = v.vaccine_id
LEFT JOIN coverage_data cd ON vs.vaccine_id = cd.vaccine_id 
    AND vs.country_id = cd.country_id 
    AND vs.year = cd.year
WHERE vs.geoarea IS NOT NULL AND vs.geoarea != 'Unknown'
GROUP BY vs.geoarea, v.vaccine_name
ORDER BY v.vaccine_name, avg_coverage DESC;

-- Urban/Rural pattern analysis
SELECT 
    CASE 
        WHEN vs.geoarea LIKE '%urban%' THEN 'Urban'
        WHEN vs.geoarea LIKE '%rural%' THEN 'Rural'
        WHEN vs.geoarea LIKE '%city%' THEN 'Urban'
        WHEN vs.geoarea LIKE '%village%' THEN 'Rural'
        ELSE 'Other/National'
    END as area_type,
    COUNT(DISTINCT vs.country_id) as num_countries,
    AVG(cd.coverage) as avg_coverage
FROM vaccine_schedule vs
LEFT JOIN coverage_data cd ON vs.vaccine_id = cd.vaccine_id 
    AND vs.country_id = cd.country_id 
    AND vs.year = cd.year
GROUP BY area_type
ORDER BY avg_coverage DESC;

-- ============================================================================
-- QUESTION 6: Has the rate of booster dose uptake increased over time?
-- ============================================================================

-- Booster dose trend analysis
SELECT 
    vs.year,
    COUNT(DISTINCT CASE WHEN vs.schedule_rounds LIKE '%boost%' THEN vs.country_id END) as countries_with_booster,
    COUNT(DISTINCT vs.country_id) as total_countries,
    ROUND(COUNT(DISTINCT CASE WHEN vs.schedule_rounds LIKE '%boost%' THEN vs.country_id END) * 100.0 / 
          COUNT(DISTINCT vs.country_id), 2) as booster_adoption_rate
FROM vaccine_schedule vs
GROUP BY vs.year
HAVING vs.year IS NOT NULL
ORDER BY vs.year;

-- Booster coverage trend by vaccine
SELECT 
    vs.year,
    v.vaccine_name,
    COUNT(CASE WHEN vs.schedule_rounds LIKE '%boost%' THEN 1 END) as booster_programs,
    AVG(cd.coverage) as avg_coverage
FROM vaccine_schedule vs
JOIN vaccines v ON vs.vaccine_id = v.vaccine_id
LEFT JOIN coverage_data cd ON vs.vaccine_id = cd.vaccine_id 
    AND vs.country_id = cd.country_id 
    AND vs.year = cd.year
WHERE vs.schedule_rounds LIKE '%boost%'
GROUP BY vs.year, v.vaccine_name
ORDER BY vs.year, v.vaccine_name;

-- ============================================================================
-- QUESTION 7: Is there a seasonal pattern in vaccination uptake?
-- ============================================================================

-- Note: This requires monthly or quarterly data which may not be in annual datasets
-- We can analyze year-over-year patterns
SELECT 
    cd.year,
    QUARTER(cd.created_at) as quarter,  -- If timestamp data available
    AVG(cd.coverage) as avg_coverage,
    COUNT(*) as records
FROM coverage_data cd
GROUP BY cd.year, QUARTER(cd.created_at)
ORDER BY cd.year, quarter;

-- Annual vaccination trends
SELECT 
    cd.year,
    AVG(cd.coverage) as avg_coverage,
    MIN(cd.coverage) as min_coverage,
    MAX(cd.coverage) as max_coverage,
    STDDEV(cd.coverage) as coverage_stddev,
    COUNT(DISTINCT cd.country_id) as num_countries
FROM coverage_data cd
WHERE cd.coverage > 0
GROUP BY cd.year
ORDER BY cd.year;

-- ============================================================================
-- QUESTION 8: How does population density relate to vaccination coverage?
-- ============================================================================

-- Note: Population density data would typically come from external demographic data
-- We can use geographic area and regional data as proxies

SELECT 
    c.who_region,
    AVG(cd.coverage) as avg_coverage,
    COUNT(DISTINCT c.country_id) as num_countries,
    SUM(cd.target_number) as total_target_population
FROM coverage_data cd
JOIN countries c ON cd.country_id = c.country_id
WHERE cd.target_number > 0
GROUP BY c.who_region
ORDER BY avg_coverage DESC;

-- ============================================================================
-- QUESTION 9: How do vaccination rates correlate with decrease in disease incidence?
-- (Duplicate of Question 1 - Providing alternative analysis)
-- ============================================================================

-- Year-over-year change in coverage vs incidence
WITH yearly_coverage AS (
    SELECT 
        country_id,
        year,
        AVG(coverage) as avg_coverage
    FROM coverage_data
    GROUP BY country_id, year
),
yearly_incidence AS (
    SELECT 
        country_id,
        year,
        AVG(incidence_rate) as avg_incidence
    FROM incidence_rate
    GROUP BY country_id, year
)
SELECT 
    c.country_name,
    yc.year,
    yc.avg_coverage,
    yi.avg_incidence,
    LAG(yc.avg_coverage) OVER (PARTITION BY yc.country_id ORDER BY yc.year) as prev_coverage,
    LAG(yi.avg_incidence) OVER (PARTITION BY yi.country_id ORDER BY yi.year) as prev_incidence
FROM yearly_coverage yc
JOIN yearly_incidence yi ON yc.country_id = yi.country_id AND yc.year = yi.year
JOIN countries c ON yc.country_id = c.country_id
ORDER BY c.country_name, yc.year;

-- ============================================================================
-- QUESTION 10: Which regions have high disease incidence despite high vaccination rates?
-- ============================================================================

-- Regions with paradox of high coverage but high incidence
WITH region_metrics AS (
    SELECT 
        c.who_region,
        AVG(cd.coverage) as avg_coverage,
        AVG(ir.incidence_rate) as avg_incidence,
        COUNT(DISTINCT c.country_id) as num_countries
    FROM coverage_data cd
    JOIN countries c ON cd.country_id = c.country_id
    JOIN incidence_rate ir ON c.country_id = ir.country_id AND cd.year = ir.year
    GROUP BY c.who_region
)
SELECT 
    who_region,
    ROUND(avg_coverage, 2) as avg_coverage_pct,
    ROUND(avg_incidence, 4) as avg_incidence_rate,
    num_countries,
    CASE 
        WHEN avg_coverage > 70 AND avg_incidence > 
             (SELECT AVG(avg_incidence) FROM region_metrics) 
        THEN 'HIGH COVERAGE, HIGH INCIDENCE'
        WHEN avg_coverage > 70 AND avg_incidence <= 
             (SELECT AVG(avg_incidence) FROM region_metrics)
        THEN 'HIGH COVERAGE, LOW INCIDENCE'
        WHEN avg_coverage <= 70 AND avg_incidence > 
             (SELECT AVG(avg_incidence) FROM region_metrics)
        THEN 'LOW COVERAGE, HIGH INCIDENCE'
        ELSE 'LOW COVERAGE, LOW INCIDENCE'
    END as category
FROM region_metrics
ORDER BY avg_incidence DESC;

-- Countries with high coverage but high disease burden
SELECT 
    c.country_name,
    c.who_region,
    AVG(cd.coverage) as avg_coverage,
    SUM(rc.cases) as total_cases,
    AVG(ir.incidence_rate) as avg_incidence
FROM coverage_data cd
JOIN countries c ON cd.country_id = c.country_id
JOIN reported_cases rc ON c.country_id = rc.country_id AND cd.year = rc.year
JOIN incidence_rate ir ON c.country_id = ir.country_id AND cd.year = ir.year
GROUP BY c.country_name, c.who_region
HAVING AVG(cd.coverage) > 70
ORDER BY total_cases DESC, avg_incidence DESC
LIMIT 20;

-- ============================================================================
-- END OF EASY LEVEL QUERIES
-- ============================================================================
