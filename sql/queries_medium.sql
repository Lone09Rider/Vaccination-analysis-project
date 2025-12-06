-- ============================================================================
-- VACCINATION ANALYSIS PROJECT - MEDIUM LEVEL QUERIES
-- ============================================================================
-- Description: SQL queries combining multiple tables for complex analysis
-- Author: Data Science Team
-- Date: December 2025
-- ============================================================================

USE vaccination_db;

-- ============================================================================
-- QUESTION 1: Is there a correlation between vaccine introduction and decrease in disease cases?
-- ============================================================================

-- Analyze cases before and after vaccine introduction
WITH vaccine_intro_years AS (
    SELECT 
        vi.country_id,
        vi.vaccine_id,
        MIN(vi.year) as intro_year
    FROM vaccine_introduction vi
    WHERE vi.intro_status = 'Yes'
    GROUP BY vi.country_id, vi.vaccine_id
)
SELECT 
    c.country_name,
    v.vaccine_name,
    d.disease_name,
    viy.intro_year,
    AVG(CASE WHEN rc.year < viy.intro_year THEN rc.cases END) as avg_cases_before,
    AVG(CASE WHEN rc.year >= viy.intro_year THEN rc.cases END) as avg_cases_after,
    AVG(CASE WHEN rc.year < viy.intro_year THEN rc.cases END) - 
    AVG(CASE WHEN rc.year >= viy.intro_year THEN rc.cases END) as case_reduction
FROM vaccine_intro_years viy
JOIN countries c ON viy.country_id = c.country_id
JOIN vaccines v ON viy.vaccine_id = v.vaccine_id
JOIN reported_cases rc ON viy.country_id = rc.country_id
JOIN diseases d ON rc.disease_id = d.disease_id
GROUP BY c.country_name, v.vaccine_name, d.disease_name, viy.intro_year
HAVING avg_cases_before IS NOT NULL AND avg_cases_after IS NOT NULL
ORDER BY case_reduction DESC
LIMIT 50;

-- ============================================================================
-- QUESTION 2: What is the trend in disease cases before and after vaccination campaigns?
-- ============================================================================

-- 5-year trend analysis around vaccine introduction
WITH intro_timeline AS (
    SELECT 
        vi.country_id,
        vi.vaccine_id,
        MIN(vi.year) as intro_year
    FROM vaccine_introduction vi
    WHERE vi.intro_status = 'Yes'
    GROUP BY vi.country_id, vi.vaccine_id
)
SELECT 
    c.country_name,
    v.vaccine_name,
    rc.year,
    it.intro_year,
    (rc.year - it.intro_year) as years_from_intro,
    SUM(rc.cases) as total_cases,
    AVG(ir.incidence_rate) as avg_incidence_rate
FROM intro_timeline it
JOIN countries c ON it.country_id = c.country_id
JOIN vaccines v ON it.vaccine_id = v.vaccine_id
JOIN reported_cases rc ON it.country_id = rc.country_id
LEFT JOIN incidence_rate ir ON rc.country_id = ir.country_id 
    AND rc.year = ir.year 
    AND rc.disease_id = ir.disease_id
WHERE rc.year BETWEEN (it.intro_year - 5) AND (it.intro_year + 5)
GROUP BY c.country_name, v.vaccine_name, rc.year, it.intro_year
ORDER BY c.country_name, v.vaccine_name, rc.year;

-- ============================================================================
-- QUESTION 3: Which diseases have shown the most significant reduction due to vaccination?
-- ============================================================================

-- Disease reduction analysis across all countries
WITH disease_trends AS (
    SELECT 
        d.disease_name,
        rc.year,
        SUM(rc.cases) as total_cases,
        AVG(ir.incidence_rate) as avg_incidence
    FROM reported_cases rc
    JOIN diseases d ON rc.disease_id = d.disease_id
    LEFT JOIN incidence_rate ir ON rc.disease_id = ir.disease_id 
        AND rc.year = ir.year 
        AND rc.country_id = ir.country_id
    GROUP BY d.disease_name, rc.year
),
early_vs_late AS (
    SELECT 
        disease_name,
        AVG(CASE WHEN year <= 2010 THEN total_cases END) as early_period_cases,
        AVG(CASE WHEN year > 2010 THEN total_cases END) as late_period_cases,
        AVG(CASE WHEN year <= 2010 THEN avg_incidence END) as early_incidence,
        AVG(CASE WHEN year > 2010 THEN avg_incidence END) as late_incidence
    FROM disease_trends
    GROUP BY disease_name
)
SELECT 
    disease_name,
    ROUND(early_period_cases, 0) as avg_cases_early,
    ROUND(late_period_cases, 0) as avg_cases_late,
    ROUND(early_period_cases - late_period_cases, 0) as case_reduction,
    ROUND(((early_period_cases - late_period_cases) / NULLIF(early_period_cases, 0)) * 100, 2) as pct_reduction,
    ROUND(early_incidence - late_incidence, 6) as incidence_reduction
FROM early_vs_late
WHERE early_period_cases > 0
ORDER BY pct_reduction DESC;

-- ============================================================================
-- QUESTION 4: What percentage of the target population has been covered by each vaccine?
-- ============================================================================

-- Coverage percentage analysis by vaccine
SELECT 
    v.vaccine_name,
    c.who_region,
    AVG(cd.coverage) as avg_coverage_pct,
    SUM(cd.target_number) as total_target_population,
    SUM(cd.doses) as total_doses_administered,
    ROUND((SUM(cd.doses) * 100.0 / NULLIF(SUM(cd.target_number), 0)), 2) as actual_coverage_rate,
    COUNT(DISTINCT cd.country_id) as num_countries
FROM coverage_data cd
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
JOIN countries c ON cd.country_id = c.country_id
WHERE cd.target_number > 0
GROUP BY v.vaccine_name, c.who_region
ORDER BY v.vaccine_name, avg_coverage_pct DESC;

-- Global vaccine coverage summary
SELECT 
    v.vaccine_name,
    ROUND(AVG(cd.coverage), 2) as global_avg_coverage,
    ROUND(MIN(cd.coverage), 2) as min_coverage,
    ROUND(MAX(cd.coverage), 2) as max_coverage,
    ROUND(STDDEV(cd.coverage), 2) as coverage_std_dev,
    COUNT(DISTINCT cd.country_id) as countries_using_vaccine,
    SUM(cd.doses) as total_doses_worldwide
FROM coverage_data cd
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
WHERE cd.coverage > 0
GROUP BY v.vaccine_name
ORDER BY global_avg_coverage DESC;

-- ============================================================================
-- QUESTION 5: How does vaccination schedule (booster doses) impact target population coverage?
-- ============================================================================

-- Schedule complexity vs coverage analysis
SELECT 
    v.vaccine_name,
    vs.schedule_rounds,
    COUNT(DISTINCT vs.country_id) as countries_with_schedule,
    AVG(cd.coverage) as avg_coverage,
    MIN(cd.coverage) as min_coverage,
    MAX(cd.coverage) as max_coverage
FROM vaccine_schedule vs
JOIN vaccines v ON vs.vaccine_id = v.vaccine_id
LEFT JOIN coverage_data cd ON vs.vaccine_id = cd.vaccine_id 
    AND vs.country_id = cd.country_id 
    AND vs.year = cd.year
WHERE vs.schedule_rounds IS NOT NULL
GROUP BY v.vaccine_name, vs.schedule_rounds
ORDER BY v.vaccine_name, avg_coverage DESC;

-- Booster impact on coverage
SELECT 
    v.vaccine_name,
    CASE 
        WHEN vs.schedule_rounds LIKE '%boost%' THEN 'With Booster'
        ELSE 'Without Booster'
    END as booster_status,
    AVG(cd.coverage) as avg_coverage,
    COUNT(DISTINCT cd.country_id) as num_countries
FROM vaccine_schedule vs
JOIN vaccines v ON vs.vaccine_id = v.vaccine_id
LEFT JOIN coverage_data cd ON vs.vaccine_id = cd.vaccine_id 
    AND vs.country_id = cd.country_id 
    AND vs.year = cd.year
GROUP BY v.vaccine_name, booster_status
ORDER BY v.vaccine_name, booster_status;

-- ============================================================================
-- QUESTION 6: Are there disparities in vaccine introduction timelines across WHO regions?
-- ============================================================================

-- Vaccine introduction timeline by region
SELECT 
    v.vaccine_name,
    c.who_region,
    MIN(vi.year) as first_introduction,
    MAX(vi.year) as last_introduction,
    (MAX(vi.year) - MIN(vi.year)) as year_range,
    COUNT(DISTINCT vi.country_id) as countries_adopted,
    ROUND(AVG(vi.year), 1) as avg_intro_year
FROM vaccine_introduction vi
JOIN vaccines v ON vi.vaccine_id = v.vaccine_id
JOIN countries c ON vi.country_id = c.country_id
WHERE vi.intro_status = 'Yes'
GROUP BY v.vaccine_name, c.who_region
ORDER BY v.vaccine_name, c.who_region;

-- Regional adoption speed comparison
WITH regional_intro AS (
    SELECT 
        c.who_region,
        v.vaccine_name,
        MIN(vi.year) as first_intro_year
    FROM vaccine_introduction vi
    JOIN countries c ON vi.country_id = c.country_id
    JOIN vaccines v ON vi.vaccine_id = v.vaccine_id
    WHERE vi.intro_status = 'Yes'
    GROUP BY c.who_region, v.vaccine_name
)
SELECT 
    vaccine_name,
    MIN(first_intro_year) as earliest_region_intro,
    MAX(first_intro_year) as latest_region_intro,
    (MAX(first_intro_year) - MIN(first_intro_year)) as disparity_years,
    COUNT(DISTINCT who_region) as regions_adopted
FROM regional_intro
GROUP BY vaccine_name
HAVING COUNT(DISTINCT who_region) > 1
ORDER BY disparity_years DESC;

-- ============================================================================
-- QUESTION 7: How does vaccine coverage correlate with disease reduction for specific antigens?
-- ============================================================================

-- Antigen-specific coverage vs disease correlation
SELECT 
    v.vaccine_name,
    d.disease_name,
    c.who_region,
    AVG(cd.coverage) as avg_coverage,
    AVG(rc.cases) as avg_cases,
    AVG(ir.incidence_rate) as avg_incidence_rate,
    COUNT(DISTINCT cd.year) as years_data
FROM coverage_data cd
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
JOIN countries c ON cd.country_id = c.country_id
LEFT JOIN reported_cases rc ON cd.country_id = rc.country_id AND cd.year = rc.year
LEFT JOIN incidence_rate ir ON cd.country_id = ir.country_id AND cd.year = ir.year
LEFT JOIN diseases d ON rc.disease_id = d.disease_id
WHERE cd.coverage > 0
GROUP BY v.vaccine_name, d.disease_name, c.who_region
HAVING avg_coverage IS NOT NULL AND avg_cases IS NOT NULL
ORDER BY v.vaccine_name, avg_coverage DESC;

-- ============================================================================
-- QUESTION 8: Regions/countries with low coverage despite high vaccine availability?
-- ============================================================================

-- Countries with vaccine available but low coverage
WITH vaccine_availability AS (
    SELECT 
        country_id,
        vaccine_id,
        year
    FROM vaccine_introduction
    WHERE intro_status = 'Yes'
)
SELECT 
    c.country_name,
    c.who_region,
    v.vaccine_name,
    va.year as intro_year,
    AVG(cd.coverage) as avg_coverage_post_intro,
    COUNT(cd.coverage_id) as coverage_records
FROM vaccine_availability va
JOIN countries c ON va.country_id = c.country_id
JOIN vaccines v ON va.vaccine_id = v.vaccine_id
LEFT JOIN coverage_data cd ON va.country_id = cd.country_id 
    AND va.vaccine_id = cd.vaccine_id 
    AND cd.year >= va.year
GROUP BY c.country_name, c.who_region, v.vaccine_name, va.year
HAVING AVG(cd.coverage) < 50 OR AVG(cd.coverage) IS NULL
ORDER BY c.who_region, avg_coverage_post_intro ASC;

-- ============================================================================
-- QUESTION 9: Coverage gaps for vaccines targeting high-priority diseases?
-- ============================================================================

-- High-priority disease coverage analysis (TB, Hepatitis B, Polio, Measles, etc.)
SELECT 
    v.vaccine_name,
    c.who_region,
    AVG(cd.coverage) as avg_coverage,
    MIN(cd.coverage) as min_coverage,
    MAX(cd.coverage) as max_coverage,
    (100 - AVG(cd.coverage)) as coverage_gap,
    COUNT(DISTINCT cd.country_id) as countries_tracked
FROM coverage_data cd
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
JOIN countries c ON cd.country_id = c.country_id
WHERE v.vaccine_name IN ('BCG', 'DTP', 'Polio', 'Measles', 'Hepatitis B', 'MMR')
   OR v.vaccine_description LIKE '%tuberculosis%'
   OR v.vaccine_description LIKE '%hepatitis%'
   OR v.vaccine_description LIKE '%polio%'
   OR v.vaccine_description LIKE '%measles%'
GROUP BY v.vaccine_name, c.who_region
ORDER BY coverage_gap DESC;

-- Countries furthest from coverage targets
SELECT 
    c.country_name,
    c.who_region,
    v.vaccine_name,
    AVG(cd.coverage) as current_coverage,
    (95 - AVG(cd.coverage)) as gap_to_95pct_target,
    CASE 
        WHEN AVG(cd.coverage) >= 95 THEN 'Target Achieved'
        WHEN AVG(cd.coverage) >= 80 THEN 'Near Target'
        WHEN AVG(cd.coverage) >= 50 THEN 'Moderate Gap'
        ELSE 'Large Gap'
    END as gap_category
FROM coverage_data cd
JOIN countries c ON cd.country_id = c.country_id
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
GROUP BY c.country_name, c.who_region, v.vaccine_name
HAVING AVG(cd.coverage) < 95
ORDER BY gap_to_95pct_target DESC
LIMIT 100;

-- ============================================================================
-- QUESTION 10: Are certain diseases more prevalent in specific geographic areas?
-- ============================================================================

-- Disease prevalence by region
SELECT 
    d.disease_name,
    c.who_region,
    SUM(rc.cases) as total_cases,
    AVG(rc.cases) as avg_cases_per_record,
    AVG(ir.incidence_rate) as avg_incidence_rate,
    COUNT(DISTINCT rc.country_id) as countries_affected
FROM reported_cases rc
JOIN diseases d ON rc.disease_id = d.disease_id
JOIN countries c ON rc.country_id = c.country_id
LEFT JOIN incidence_rate ir ON rc.disease_id = ir.disease_id 
    AND rc.country_id = ir.country_id 
    AND rc.year = ir.year
GROUP BY d.disease_name, c.who_region
ORDER BY total_cases DESC;

-- Regional disease burden ranking
WITH regional_cases AS (
    SELECT 
        c.who_region,
        d.disease_name,
        SUM(rc.cases) as total_cases,
        RANK() OVER (PARTITION BY c.who_region ORDER BY SUM(rc.cases) DESC) as disease_rank
    FROM reported_cases rc
    JOIN countries c ON rc.country_id = c.country_id
    JOIN diseases d ON rc.disease_id = d.disease_id
    GROUP BY c.who_region, d.disease_name
)
SELECT 
    who_region,
    disease_name,
    total_cases,
    disease_rank
FROM regional_cases
WHERE disease_rank <= 5
ORDER BY who_region, disease_rank;

-- ============================================================================
-- END OF MEDIUM LEVEL QUERIES
-- ============================================================================
