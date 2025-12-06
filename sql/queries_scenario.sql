-- ============================================================================
-- VACCINATION ANALYSIS PROJECT - SCENARIO-BASED QUERIES
-- ============================================================================
-- Description: Real-world scenario analysis queries for decision support
-- Author: Data Science Team
-- Date: December 2025
-- ============================================================================

USE vaccination_db;

-- ============================================================================
-- SCENARIO 1: Government health agency wants to identify regions with low
-- vaccination coverage to allocate resources effectively
-- ============================================================================

-- Identify priority regions for intervention
WITH coverage_summary AS (
    SELECT 
        c.country_name,
        c.who_region,
        c.iso_3_code,
        AVG(cd.coverage) as avg_coverage,
        SUM(cd.target_number) as total_target_population,
        SUM(cd.doses) as total_doses_given,
        (SUM(cd.target_number) - SUM(cd.doses)) as unvaccinated_population
    FROM coverage_data cd
    JOIN countries c ON cd.country_id = c.country_id
    WHERE cd.year >= YEAR(CURDATE()) - 3  -- Last 3 years
    GROUP BY c.country_name, c.who_region, c.iso_3_code
)
SELECT 
    country_name,
    who_region,
    ROUND(avg_coverage, 2) as avg_coverage_pct,
    total_target_population,
    unvaccinated_population,
    ROUND((unvaccinated_population * 100.0 / NULLIF(total_target_population, 0)), 2) as pct_unvaccinated,
    CASE 
        WHEN avg_coverage < 50 THEN 'CRITICAL - Immediate Action Required'
        WHEN avg_coverage < 70 THEN 'HIGH PRIORITY - Resource Allocation Needed'
        WHEN avg_coverage < 90 THEN 'MODERATE - Targeted Interventions'
        ELSE 'LOW PRIORITY - Maintain Current Programs'
    END as priority_level
FROM coverage_summary
ORDER BY avg_coverage ASC, unvaccinated_population DESC
LIMIT 50;

-- Resource allocation recommendations by vaccine type
SELECT 
    v.vaccine_name,
    c.who_region,
    COUNT(DISTINCT c.country_id) as countries_needing_support,
    AVG(cd.coverage) as current_avg_coverage,
    (95 - AVG(cd.coverage)) as gap_to_target,
    SUM(cd.target_number - cd.doses) as additional_doses_needed
FROM coverage_data cd
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
JOIN countries c ON cd.country_id = c.country_id
WHERE cd.coverage < 90 AND cd.year >= YEAR(CURDATE()) - 2
GROUP BY v.vaccine_name, c.who_region
HAVING AVG(cd.coverage) < 90
ORDER BY gap_to_target DESC, additional_doses_needed DESC;

-- ============================================================================
-- SCENARIO 2: Public health organization wants to evaluate effectiveness
-- of a measles vaccination campaign launched five years ago
-- ============================================================================

-- Measles campaign impact analysis
WITH campaign_year AS (
    SELECT YEAR(CURDATE()) - 5 as launch_year
),
before_campaign AS (
    SELECT 
        c.country_id,
        AVG(cd.coverage) as avg_coverage,
        AVG(rc.cases) as avg_cases,
        AVG(ir.incidence_rate) as avg_incidence
    FROM coverage_data cd
    JOIN countries c ON cd.country_id = c.country_id
    JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
    LEFT JOIN reported_cases rc ON cd.country_id = rc.country_id AND cd.year = rc.year
    LEFT JOIN incidence_rate ir ON cd.country_id = ir.country_id AND cd.year = ir.year
    WHERE (v.vaccine_name LIKE '%measles%' OR v.vaccine_name LIKE '%MMR%')
      AND cd.year < (SELECT launch_year FROM campaign_year)
      AND cd.year >= (SELECT launch_year FROM campaign_year) - 5
    GROUP BY c.country_id
),
after_campaign AS (
    SELECT 
        c.country_id,
        AVG(cd.coverage) as avg_coverage,
        AVG(rc.cases) as avg_cases,
        AVG(ir.incidence_rate) as avg_incidence
    FROM coverage_data cd
    JOIN countries c ON cd.country_id = c.country_id
    JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
    LEFT JOIN reported_cases rc ON cd.country_id = rc.country_id AND cd.year = rc.year
    LEFT JOIN incidence_rate ir ON cd.country_id = ir.country_id AND cd.year = ir.year
    WHERE (v.vaccine_name LIKE '%measles%' OR v.vaccine_name LIKE '%MMR%')
      AND cd.year >= (SELECT launch_year FROM campaign_year)
    GROUP BY c.country_id
)
SELECT 
    c.country_name,
    c.who_region,
    ROUND(bc.avg_coverage, 2) as coverage_before,
    ROUND(ac.avg_coverage, 2) as coverage_after,
    ROUND(ac.avg_coverage - bc.avg_coverage, 2) as coverage_improvement,
    ROUND(bc.avg_cases, 0) as avg_cases_before,
    ROUND(ac.avg_cases, 0) as avg_cases_after,
    ROUND(bc.avg_cases - ac.avg_cases, 0) as case_reduction,
    ROUND(((bc.avg_cases - ac.avg_cases) / NULLIF(bc.avg_cases, 0)) * 100, 2) as pct_reduction,
    CASE 
        WHEN (ac.avg_coverage - bc.avg_coverage) > 20 AND (bc.avg_cases - ac.avg_cases) > 0 
            THEN 'HIGHLY EFFECTIVE'
        WHEN (ac.avg_coverage - bc.avg_coverage) > 10 AND (bc.avg_cases - ac.avg_cases) > 0 
            THEN 'EFFECTIVE'
        WHEN (ac.avg_coverage - bc.avg_coverage) > 0 
            THEN 'MODERATELY EFFECTIVE'
        ELSE 'NEEDS REVIEW'
    END as effectiveness_rating
FROM before_campaign bc
JOIN after_campaign ac ON bc.country_id = ac.country_id
JOIN countries c ON bc.country_id = c.country_id
ORDER BY coverage_improvement DESC, case_reduction DESC;

-- ============================================================================
-- SCENARIO 3: Vaccine manufacturer wants to estimate vaccine demand
-- for a specific disease in the upcoming year
-- ============================================================================

-- Demand forecasting model
WITH historical_demand AS (
    SELECT 
        cd.year,
        v.vaccine_name,
        SUM(cd.doses) as total_doses,
        SUM(cd.target_number) as total_target,
        AVG(cd.coverage) as avg_coverage
    FROM coverage_data cd
    JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
    WHERE cd.year >= YEAR(CURDATE()) - 5
    GROUP BY cd.year, v.vaccine_name
),
trend_analysis AS (
    SELECT 
        vaccine_name,
        AVG(total_doses) as avg_annual_doses,
        STDDEV(total_doses) as dose_std_dev,
        (MAX(total_doses) - MIN(total_doses)) / NULLIF((MAX(year) - MIN(year)), 0) as annual_growth,
        MAX(year) as latest_year
    FROM historical_demand
    GROUP BY vaccine_name
)
SELECT 
    vaccine_name,
    ROUND(avg_annual_doses, 0) as current_avg_demand,
    ROUND(dose_std_dev, 0) as demand_variability,
    ROUND(annual_growth, 0) as annual_growth_rate,
    ROUND(avg_annual_doses + annual_growth, 0) as projected_next_year_demand,
    ROUND((avg_annual_doses + annual_growth) * 1.1, 0) as recommended_production_10pct_buffer,
    ROUND((avg_annual_doses + annual_growth) * 1.2, 0) as recommended_production_20pct_buffer
FROM trend_analysis
ORDER BY projected_next_year_demand DESC;

-- Regional demand forecast
SELECT 
    c.who_region,
    v.vaccine_name,
    SUM(cd.target_number) as current_target_population,
    AVG(cd.coverage) as current_coverage,
    SUM(cd.target_number) * (95 - AVG(cd.coverage)) / 100 as additional_doses_for_95pct,
    SUM(cd.doses) as current_annual_doses,
    ROUND(SUM(cd.doses) * 1.15, 0) as projected_demand_15pct_growth
FROM coverage_data cd
JOIN countries c ON cd.country_id = c.country_id
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
WHERE cd.year >= YEAR(CURDATE()) - 2
GROUP BY c.who_region, v.vaccine_name
ORDER BY projected_demand_15pct_growth DESC;

-- ============================================================================
-- SCENARIO 4: Sudden influenza outbreak - authorities need to ramp up
-- vaccination efforts in a specific region
-- ============================================================================

-- Outbreak response analysis (using general disease as example)
SELECT 
    c.country_name,
    c.who_region,
    c.iso_3_code,
    SUM(cd.target_number) as target_population,
    AVG(cd.coverage) as current_coverage,
    SUM(cd.target_number) * (100 - AVG(cd.coverage)) / 100 as unvaccinated_population,
    SUM(cd.doses) as doses_already_administered,
    SUM(cd.target_number) - SUM(cd.doses) as additional_doses_needed,
    CASE 
        WHEN AVG(cd.coverage) < 30 THEN 'Deploy Mobile Units + Mass Campaigns'
        WHEN AVG(cd.coverage) < 60 THEN 'Intensify Fixed Sites + Outreach'
        WHEN AVG(cd.coverage) < 80 THEN 'Targeted Mop-up Campaigns'
        ELSE 'Routine + Catch-up Services'
    END as recommended_strategy
FROM coverage_data cd
JOIN countries c ON cd.country_id = c.country_id
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
WHERE c.who_region = 'EUR'  -- Example: European region outbreak
  AND cd.year = (SELECT MAX(year) FROM coverage_data)
GROUP BY c.country_name, c.who_region, c.iso_3_code
ORDER BY unvaccinated_population DESC;

-- Healthcare capacity assessment for outbreak response
SELECT 
    c.who_region,
    COUNT(DISTINCT c.country_id) as countries_in_region,
    SUM(cd.target_number) as total_population_at_risk,
    AVG(cd.coverage) as regional_avg_coverage,
    SUM(cd.target_number) * (100 - AVG(cd.coverage)) / 100 as people_to_vaccinate,
    ROUND(SUM(cd.target_number) * (100 - AVG(cd.coverage)) / 100 / 30, 0) as daily_vaccination_target_30days,
    ROUND(SUM(cd.target_number) * (100 - AVG(cd.coverage)) / 100 / 90, 0) as daily_vaccination_target_90days
FROM coverage_data cd
JOIN countries c ON cd.country_id = c.country_id
WHERE cd.year = (SELECT MAX(year) FROM coverage_data)
GROUP BY c.who_region
ORDER BY people_to_vaccinate DESC;

-- ============================================================================
-- SCENARIO 5: Researchers want to explore polio incidence rates in
-- populations with no vaccination coverage
-- ============================================================================

-- Polio in unvaccinated populations
SELECT 
    c.country_name,
    c.who_region,
    rc.year,
    rc.cases as polio_cases,
    ir.incidence_rate as polio_incidence,
    COALESCE(cd.coverage, 0) as vaccination_coverage,
    CASE 
        WHEN COALESCE(cd.coverage, 0) = 0 THEN 'No Vaccination'
        WHEN cd.coverage < 25 THEN 'Very Low Coverage'
        WHEN cd.coverage < 50 THEN 'Low Coverage'
        ELSE 'Moderate+ Coverage'
    END as coverage_category
FROM reported_cases rc
JOIN countries c ON rc.country_id = c.country_id
JOIN diseases d ON rc.disease_id = d.disease_id
LEFT JOIN incidence_rate ir ON rc.country_id = ir.country_id 
    AND rc.year = ir.year 
    AND rc.disease_id = ir.disease_id
LEFT JOIN coverage_data cd ON rc.country_id = cd.country_id 
    AND rc.year = cd.year
LEFT JOIN vaccines v ON cd.vaccine_id = v.vaccine_id 
    AND v.vaccine_name LIKE '%polio%'
WHERE d.disease_name LIKE '%polio%'
ORDER BY vaccination_coverage ASC, polio_cases DESC;

-- Comparative analysis: vaccinated vs unvaccinated populations
WITH coverage_groups AS (
    SELECT 
        CASE 
            WHEN COALESCE(cd.coverage, 0) = 0 THEN 'No Vaccination'
            WHEN cd.coverage < 50 THEN 'Low Coverage (1-49%)'
            WHEN cd.coverage < 80 THEN 'Medium Coverage (50-79%)'
            ELSE 'High Coverage (80%+)'
        END as coverage_level,
        rc.cases,
        ir.incidence_rate
    FROM reported_cases rc
    JOIN diseases d ON rc.disease_id = d.disease_id
    LEFT JOIN coverage_data cd ON rc.country_id = cd.country_id AND rc.year = cd.year
    LEFT JOIN vaccines v ON cd.vaccine_id = v.vaccine_id AND v.vaccine_name LIKE '%polio%'
    LEFT JOIN incidence_rate ir ON rc.country_id = ir.country_id 
        AND rc.year = ir.year 
        AND rc.disease_id = ir.disease_id
    WHERE d.disease_name LIKE '%polio%'
)
SELECT 
    coverage_level,
    COUNT(*) as data_points,
    ROUND(AVG(cases), 2) as avg_cases,
    ROUND(MAX(cases), 0) as max_cases,
    ROUND(AVG(incidence_rate), 6) as avg_incidence_rate,
    ROUND(MAX(incidence_rate), 6) as max_incidence_rate
FROM coverage_groups
GROUP BY coverage_level
ORDER BY 
    CASE coverage_level
        WHEN 'No Vaccination' THEN 1
        WHEN 'Low Coverage (1-49%)' THEN 2
        WHEN 'Medium Coverage (50-79%)' THEN 3
        WHEN 'High Coverage (80%+)' THEN 4
    END;

-- ============================================================================
-- SCENARIO 6: WHO wants to track global progress toward 95% measles
-- vaccination coverage by 2030
-- ============================================================================

-- Global progress tracking toward 95% target
WITH current_status AS (
    SELECT 
        c.country_name,
        c.who_region,
        AVG(cd.coverage) as current_coverage,
        MAX(cd.year) as latest_year
    FROM coverage_data cd
    JOIN countries c ON cd.country_id = c.country_id
    JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
    WHERE (v.vaccine_name LIKE '%measles%' OR v.vaccine_name LIKE '%MMR%')
    GROUP BY c.country_name, c.who_region
),
progress_metrics AS (
    SELECT 
        who_region,
        COUNT(*) as total_countries,
        SUM(CASE WHEN current_coverage >= 95 THEN 1 ELSE 0 END) as countries_at_target,
        SUM(CASE WHEN current_coverage >= 80 AND current_coverage < 95 THEN 1 ELSE 0 END) as countries_near_target,
        SUM(CASE WHEN current_coverage >= 50 AND current_coverage < 80 THEN 1 ELSE 0 END) as countries_moderate,
        SUM(CASE WHEN current_coverage < 50 THEN 1 ELSE 0 END) as countries_far_from_target,
        AVG(current_coverage) as regional_avg_coverage,
        (95 - AVG(current_coverage)) as avg_gap_to_target
    FROM current_status
    GROUP BY who_region
)
SELECT 
    who_region,
    total_countries,
    countries_at_target,
    ROUND(countries_at_target * 100.0 / total_countries, 2) as pct_at_target,
    countries_near_target,
    countries_moderate,
    countries_far_from_target,
    ROUND(regional_avg_coverage, 2) as current_avg_coverage,
    ROUND(avg_gap_to_target, 2) as gap_to_95pct,
    CASE 
        WHEN countries_at_target * 100.0 / total_countries >= 90 THEN 'ON TRACK'
        WHEN countries_at_target * 100.0 / total_countries >= 70 THEN 'GOOD PROGRESS'
        WHEN countries_at_target * 100.0 / total_countries >= 50 THEN 'MODERATE PROGRESS'
        ELSE 'NEEDS ACCELERATION'
    END as progress_status
FROM progress_metrics
ORDER BY pct_at_target DESC;

-- Trajectory analysis
WITH yearly_progress AS (
    SELECT 
        cd.year,
        AVG(cd.coverage) as global_avg_coverage,
        COUNT(DISTINCT CASE WHEN cd.coverage >= 95 THEN cd.country_id END) as countries_at_95
    FROM coverage_data cd
    JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
    WHERE (v.vaccine_name LIKE '%measles%' OR v.vaccine_name LIKE '%MMR%')
    GROUP BY cd.year
)
SELECT 
    year,
    ROUND(global_avg_coverage, 2) as avg_coverage,
    countries_at_95,
    global_avg_coverage - LAG(global_avg_coverage) OVER (ORDER BY year) as year_over_year_change,
    CASE 
        WHEN year >= 2030 THEN 'TARGET YEAR OR BEYOND'
        WHEN global_avg_coverage >= 95 THEN 'TARGET ACHIEVED'
        WHEN (95 - global_avg_coverage) / (2030 - year) <= 2 THEN 'ON TRACK'
        ELSE 'NEEDS ACCELERATION'
    END as trajectory_status
FROM yearly_progress
ORDER BY year DESC;

-- ============================================================================
-- SCENARIO 7: Health agency wants to allocate vaccines to high-risk
-- populations (children under 5 and elderly)
-- ============================================================================

-- High-risk population targeting
SELECT 
    c.country_name,
    c.who_region,
    v.vaccine_name,
    vs.target_pop_description,
    vs.age_administered,
    COUNT(*) as program_count,
    AVG(cd.coverage) as avg_coverage,
    SUM(cd.target_number) as target_population_size,
    SUM(cd.target_number - cd.doses) as unvaccinated_high_risk
FROM vaccine_schedule vs
JOIN countries c ON vs.country_id = c.country_id
JOIN vaccines v ON vs.vaccine_id = v.vaccine_id
LEFT JOIN coverage_data cd ON vs.country_id = cd.country_id 
    AND vs.vaccine_id = cd.vaccine_id 
    AND vs.year = cd.year
WHERE (vs.target_pop_description LIKE '%child%'
    OR vs.target_pop_description LIKE '%infant%'
    OR vs.target_pop_description LIKE '%under%5%'
    OR vs.target_pop_description LIKE '%elderly%'
    OR vs.target_pop_description LIKE '%senior%'
    OR vs.age_administered LIKE '%month%'
    OR vs.age_administered LIKE '%year%')
GROUP BY c.country_name, c.who_region, v.vaccine_name, vs.target_pop_description, vs.age_administered
HAVING AVG(cd.coverage) < 80 OR AVG(cd.coverage) IS NULL
ORDER BY unvaccinated_high_risk DESC, avg_coverage ASC
LIMIT 100;

-- ============================================================================
-- SCENARIO 8: Non-profit wants to detect disparities in vaccination coverage
-- across different socioeconomic groups within a country
-- ============================================================================

-- Regional disparity analysis within countries
SELECT 
    c.country_name,
    c.who_region,
    v.vaccine_name,
    MIN(cd.coverage) as min_coverage,
    MAX(cd.coverage) as max_coverage,
    AVG(cd.coverage) as avg_coverage,
    STDDEV(cd.coverage) as coverage_std_dev,
    (MAX(cd.coverage) - MIN(cd.coverage)) as coverage_disparity,
    CASE 
        WHEN (MAX(cd.coverage) - MIN(cd.coverage)) > 40 THEN 'HIGH DISPARITY'
        WHEN (MAX(cd.coverage) - MIN(cd.coverage)) > 20 THEN 'MODERATE DISPARITY'
        WHEN (MAX(cd.coverage) - MIN(cd.coverage)) > 10 THEN 'LOW DISPARITY'
        ELSE 'MINIMAL DISPARITY'
    END as disparity_level
FROM coverage_data cd
JOIN countries c ON cd.country_id = c.country_id
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
WHERE cd.year >= YEAR(CURDATE()) - 3
GROUP BY c.country_name, c.who_region, v.vaccine_name
HAVING COUNT(DISTINCT cd.coverage) > 1
ORDER BY coverage_disparity DESC;

-- ============================================================================
-- SCENARIO 9: Authorities want to determine how vaccination rates vary
-- throughout the year (seasonal patterns)
-- ============================================================================

-- Yearly trend analysis (seasonal analysis would require monthly data)
SELECT 
    cd.year,
    QUARTER(cd.created_at) as quarter,
    AVG(cd.coverage) as avg_coverage,
    SUM(cd.doses) as total_doses,
    COUNT(DISTINCT cd.country_id) as countries_reporting
FROM coverage_data cd
WHERE cd.created_at IS NOT NULL
GROUP BY cd.year, QUARTER(cd.created_at)
ORDER BY cd.year, quarter;

-- Monthly patterns if data available
SELECT 
    MONTH(cd.created_at) as month,
    MONTHNAME(cd.created_at) as month_name,
    AVG(cd.coverage) as avg_coverage,
    SUM(cd.doses) as total_doses,
    COUNT(*) as records
FROM coverage_data cd
WHERE cd.created_at IS NOT NULL
GROUP BY MONTH(cd.created_at), MONTHNAME(cd.created_at)
ORDER BY month;

-- ============================================================================
-- SCENARIO 10: Compare effectiveness of different vaccination strategies
-- (door-to-door vs. centralized clinics)
-- ============================================================================

-- Strategy comparison based on geographic deployment
WITH strategy_classification AS (
    SELECT 
        cd.country_id,
        v.vaccine_name,
        vs.geoarea,
        vs.source_comment,
        AVG(cd.coverage) as avg_coverage,
        CASE 
            WHEN vs.source_comment LIKE '%door%to%door%' 
                OR vs.source_comment LIKE '%outreach%'
                OR vs.source_comment LIKE '%mobile%' 
                THEN 'Door-to-Door/Outreach'
            WHEN vs.source_comment LIKE '%clinic%' 
                OR vs.source_comment LIKE '%center%'
                OR vs.source_comment LIKE '%facility%' 
                THEN 'Centralized Clinic'
            WHEN vs.geoarea LIKE '%rural%' THEN 'Rural (Likely Outreach)'
            WHEN vs.geoarea LIKE '%urban%' THEN 'Urban (Likely Clinic)'
            ELSE 'Mixed/Unspecified'
        END as strategy_type
    FROM coverage_data cd
    JOIN vaccine_schedule vs ON cd.country_id = vs.country_id 
        AND cd.vaccine_id = vs.vaccine_id 
        AND cd.year = vs.year
    JOIN vaccines v ON cd.vaccine_id = v.vaccine_id
    GROUP BY cd.country_id, v.vaccine_name, vs.geoarea, vs.source_comment
)
SELECT 
    strategy_type,
    COUNT(DISTINCT country_id) as countries_using_strategy,
    ROUND(AVG(avg_coverage), 2) as avg_coverage,
    ROUND(MIN(avg_coverage), 2) as min_coverage,
    ROUND(MAX(avg_coverage), 2) as max_coverage,
    ROUND(STDDEV(avg_coverage), 2) as coverage_variability
FROM strategy_classification
WHERE strategy_type != 'Mixed/Unspecified'
GROUP BY strategy_type
ORDER BY avg_coverage DESC;

-- Effectiveness by area type
SELECT 
    vs.geoarea,
    AVG(cd.coverage) as avg_coverage,
    COUNT(DISTINCT cd.country_id) as countries,
    SUM(cd.doses) as total_doses_delivered,
    SUM(cd.target_number) as total_target_population,
    ROUND(SUM(cd.doses) * 100.0 / NULLIF(SUM(cd.target_number), 0), 2) as delivery_rate
FROM coverage_data cd
JOIN vaccine_schedule vs ON cd.country_id = vs.country_id 
    AND cd.vaccine_id = vs.vaccine_id 
    AND cd.year = vs.year
WHERE vs.geoarea IS NOT NULL AND vs.geoarea != 'Unknown'
GROUP BY vs.geoarea
ORDER BY avg_coverage DESC;

-- ============================================================================
-- END OF SCENARIO-BASED QUERIES
-- ============================================================================
