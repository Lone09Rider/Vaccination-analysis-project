-- ============================================================================
-- VACCINATION ANALYSIS PROJECT - DATABASE SCHEMA
-- ============================================================================
-- Description: Creates normalized database schema for vaccination analysis
-- Author: Data Science Team
-- Date: December 2025
-- Database: MySQL / PostgreSQL compatible
-- ============================================================================

-- Create database (uncomment if needed)
-- CREATE DATABASE IF NOT EXISTS vaccination_db;
-- USE vaccination_db;

-- ============================================================================
-- DROP EXISTING TABLES (if recreating schema)
-- ============================================================================

DROP TABLE IF EXISTS vaccine_schedule;
DROP TABLE IF EXISTS vaccine_introduction;
DROP TABLE IF EXISTS reported_cases;
DROP TABLE IF EXISTS incidence_rate;
DROP TABLE IF EXISTS coverage_data;
DROP TABLE IF EXISTS vaccines;
DROP TABLE IF EXISTS diseases;
DROP TABLE IF EXISTS countries;

-- ============================================================================
-- DIMENSION TABLES
-- ============================================================================

-- Countries Table
CREATE TABLE countries (
    country_id INT AUTO_INCREMENT PRIMARY KEY,
    iso_3_code VARCHAR(3) UNIQUE NOT NULL,
    country_name VARCHAR(255) NOT NULL,
    who_region VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_iso_code (iso_3_code),
    INDEX idx_region (who_region)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Vaccines Table
CREATE TABLE vaccines (
    vaccine_id INT AUTO_INCREMENT PRIMARY KEY,
    vaccine_code VARCHAR(50) UNIQUE NOT NULL,
    vaccine_name VARCHAR(255) NOT NULL,
    vaccine_description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_vaccine_code (vaccine_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Diseases Table
CREATE TABLE diseases (
    disease_id INT AUTO_INCREMENT PRIMARY KEY,
    disease_code VARCHAR(50) UNIQUE NOT NULL,
    disease_name VARCHAR(255) NOT NULL,
    disease_description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_disease_code (disease_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- FACT TABLES
-- ============================================================================

-- Coverage Data Table
CREATE TABLE coverage_data (
    coverage_id INT AUTO_INCREMENT PRIMARY KEY,
    country_id INT NOT NULL,
    year INT NOT NULL,
    vaccine_id INT NOT NULL,
    coverage_category VARCHAR(100),
    coverage_category_description TEXT,
    target_number INT,
    doses INT,
    coverage DECIMAL(5,2),  -- Percentage with 2 decimal places
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (country_id) REFERENCES countries(country_id) ON DELETE CASCADE,
    FOREIGN KEY (vaccine_id) REFERENCES vaccines(vaccine_id) ON DELETE CASCADE,
    INDEX idx_year (year),
    INDEX idx_country_year (country_id, year),
    INDEX idx_vaccine (vaccine_id),
    UNIQUE KEY unique_coverage (country_id, year, vaccine_id, coverage_category)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Incidence Rate Table
CREATE TABLE incidence_rate (
    incidence_id INT AUTO_INCREMENT PRIMARY KEY,
    country_id INT NOT NULL,
    year INT NOT NULL,
    disease_id INT NOT NULL,
    denominator VARCHAR(100),  -- Per live births, per population, etc.
    incidence_rate DECIMAL(15,6),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (country_id) REFERENCES countries(country_id) ON DELETE CASCADE,
    FOREIGN KEY (disease_id) REFERENCES diseases(disease_id) ON DELETE CASCADE,
    INDEX idx_year (year),
    INDEX idx_country_year (country_id, year),
    INDEX idx_disease (disease_id),
    UNIQUE KEY unique_incidence (country_id, year, disease_id, denominator)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Reported Cases Table
CREATE TABLE reported_cases (
    case_id INT AUTO_INCREMENT PRIMARY KEY,
    country_id INT NOT NULL,
    year INT NOT NULL,
    disease_id INT NOT NULL,
    cases INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (country_id) REFERENCES countries(country_id) ON DELETE CASCADE,
    FOREIGN KEY (disease_id) REFERENCES diseases(disease_id) ON DELETE CASCADE,
    INDEX idx_year (year),
    INDEX idx_country_year (country_id, year),
    INDEX idx_disease (disease_id),
    UNIQUE KEY unique_case (country_id, year, disease_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Vaccine Introduction Table
CREATE TABLE vaccine_introduction (
    intro_id INT AUTO_INCREMENT PRIMARY KEY,
    country_id INT NOT NULL,
    year INT NOT NULL,
    vaccine_id INT NOT NULL,
    intro_status VARCHAR(10) NOT NULL,  -- 'Yes' or 'No'
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (country_id) REFERENCES countries(country_id) ON DELETE CASCADE,
    FOREIGN KEY (vaccine_id) REFERENCES vaccines(vaccine_id) ON DELETE CASCADE,
    INDEX idx_year (year),
    INDEX idx_country (country_id),
    INDEX idx_vaccine (vaccine_id),
    UNIQUE KEY unique_intro (country_id, year, vaccine_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Vaccine Schedule Table
CREATE TABLE vaccine_schedule (
    schedule_id INT AUTO_INCREMENT PRIMARY KEY,
    country_id INT NOT NULL,
    year INT NOT NULL,
    vaccine_id INT NOT NULL,
    schedule_rounds VARCHAR(100),  -- Dose 1, Dose 2, Booster, etc.
    target_pop VARCHAR(100),
    target_pop_description TEXT,
    geoarea VARCHAR(255),
    age_administered VARCHAR(100),
    source_comment TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (country_id) REFERENCES countries(country_id) ON DELETE CASCADE,
    FOREIGN KEY (vaccine_id) REFERENCES vaccines(vaccine_id) ON DELETE CASCADE,
    INDEX idx_year (year),
    INDEX idx_country (country_id),
    INDEX idx_vaccine (vaccine_id),
    INDEX idx_schedule_round (schedule_rounds)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- VIEWS FOR EASY DATA ACCESS
-- ============================================================================

-- Comprehensive Coverage View
CREATE OR REPLACE VIEW vw_coverage_details AS
SELECT 
    cd.coverage_id,
    c.country_name,
    c.iso_3_code,
    c.who_region,
    cd.year,
    v.vaccine_name,
    v.vaccine_code,
    cd.coverage_category,
    cd.target_number,
    cd.doses,
    cd.coverage
FROM coverage_data cd
JOIN countries c ON cd.country_id = c.country_id
JOIN vaccines v ON cd.vaccine_id = v.vaccine_id;

-- Comprehensive Incidence View
CREATE OR REPLACE VIEW vw_incidence_details AS
SELECT 
    ir.incidence_id,
    c.country_name,
    c.iso_3_code,
    c.who_region,
    ir.year,
    d.disease_name,
    d.disease_code,
    ir.denominator,
    ir.incidence_rate
FROM incidence_rate ir
JOIN countries c ON ir.country_id = c.country_id
JOIN diseases d ON ir.disease_id = d.disease_id;

-- Comprehensive Cases View
CREATE OR REPLACE VIEW vw_cases_details AS
SELECT 
    rc.case_id,
    c.country_name,
    c.iso_3_code,
    c.who_region,
    rc.year,
    d.disease_name,
    d.disease_code,
    rc.cases
FROM reported_cases rc
JOIN countries c ON rc.country_id = c.country_id
JOIN diseases d ON rc.disease_id = d.disease_id;

-- Vaccine Introduction View
CREATE OR REPLACE VIEW vw_vaccine_intro_details AS
SELECT 
    vi.intro_id,
    c.country_name,
    c.iso_3_code,
    c.who_region,
    vi.year,
    v.vaccine_name,
    v.vaccine_code,
    vi.intro_status
FROM vaccine_introduction vi
JOIN countries c ON vi.country_id = c.country_id
JOIN vaccines v ON vi.vaccine_id = v.vaccine_id;

-- ============================================================================
-- SAMPLE DATA INSERTION (Optional - for testing)
-- ============================================================================

-- Note: Actual data will be loaded using Python scripts
-- This is just to show the structure

/*
-- Sample Countries
INSERT INTO countries (iso_3_code, country_name, who_region) VALUES
('USA', 'United States', 'AMR'),
('IND', 'India', 'SEAR'),
('CHN', 'China', 'WPR'),
('BRA', 'Brazil', 'AMR'),
('GBR', 'United Kingdom', 'EUR');

-- Sample Vaccines
INSERT INTO vaccines (vaccine_code, vaccine_name, vaccine_description) VALUES
('BCG', 'BCG', 'Bacillus Calmette-Guerin vaccine for tuberculosis'),
('DTP', 'DTP', 'Diphtheria, tetanus, pertussis vaccine'),
('MMR', 'MMR', 'Measles, mumps, rubella vaccine'),
('POL', 'Polio', 'Polio vaccine'),
('HEP', 'Hepatitis B', 'Hepatitis B vaccine');

-- Sample Diseases
INSERT INTO diseases (disease_code, disease_name, disease_description) VALUES
('TB', 'Tuberculosis', 'Bacterial infection primarily affecting the lungs'),
('DIPH', 'Diphtheria', 'Bacterial infection affecting throat and airways'),
('MEAS', 'Measles', 'Highly contagious viral disease'),
('POL', 'Polio', 'Poliomyelitis viral infection'),
('HEPB', 'Hepatitis B', 'Viral infection affecting the liver');
*/

-- ============================================================================
-- USEFUL QUERIES FOR VERIFICATION
-- ============================================================================

-- Check table row counts
/*
SELECT 'countries' as table_name, COUNT(*) as row_count FROM countries
UNION ALL
SELECT 'vaccines', COUNT(*) FROM vaccines
UNION ALL
SELECT 'diseases', COUNT(*) FROM diseases
UNION ALL
SELECT 'coverage_data', COUNT(*) FROM coverage_data
UNION ALL
SELECT 'incidence_rate', COUNT(*) FROM incidence_rate
UNION ALL
SELECT 'reported_cases', COUNT(*) FROM reported_cases
UNION ALL
SELECT 'vaccine_introduction', COUNT(*) FROM vaccine_introduction
UNION ALL
SELECT 'vaccine_schedule', COUNT(*) FROM vaccine_schedule;
*/

-- ============================================================================
-- END OF SCHEMA
-- ============================================================================

-- Notes for PostgreSQL users:
-- 1. Replace AUTO_INCREMENT with SERIAL
-- 2. Replace ENGINE=InnoDB with appropriate PostgreSQL settings
-- 3. CREATE OR REPLACE VIEW is supported in both MySQL 8.0+ and PostgreSQL
