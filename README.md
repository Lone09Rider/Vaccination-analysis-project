# Vaccination Data Analysis and Visualization Project

A comprehensive public health data analysis project focusing on global vaccination coverage, disease incidence trends, and vaccination effectiveness using Python, SQL, and Power BI.

## 🎯 Project Overview

**Domain**: Public Health and Epidemiology  
**Objective**: Analyze global vaccination data to understand trends in vaccination coverage, disease incidence, and effectiveness

### Business Use Cases
- **Public Health Strategy**: Assess vaccination program effectiveness across regions and identify low-coverage areas
- **Disease Prevention**: Identify diseases with high incidence rates despite vaccination efforts
- **Resource Allocation**: Determine regions needing targeted resources and forecast vaccine demand
- **Global Health Policy**: Provide data-driven recommendations for vaccination policy formulation

## 📊 Skills & Technologies

### Data Stack
- **Python**: Data cleaning, EDA, statistical analysis
- **SQL**: Database queries and data analysis
- **Power BI**: Interactive dashboards and business intelligence
- **Jupyter Notebooks**: Data exploration and visualization

### Key Libraries
- pandas, numpy - Data manipulation
- matplotlib, seaborn, plotly - Visualization
- scipy.stats - Statistical analysis
- sqlite3 - Database operations

## 📁 Project Structure

```
vaccination-analysis-project/
├── data/
│   ├── raw/                          # Original 500K+ records per dataset
│   │   ├── coverage_data.csv
│   │   ├── incidence_rate_data.csv
│   │   ├── reported_cases_data.csv
│   │   ├── vaccine_introduction_data.csv
│   │   └── vaccine_schedule_data.csv
│   └── cleaned/                      # Processed and validated data
│       ├── coverage_cleaned.csv
│       ├── incidence_rate_cleaned.csv
│       ├── reported_cases_cleaned.csv
│       ├── vaccine_introduction_cleaned.csv
│       └── vaccine_schedule_cleaned.csv
├── notebooks/
│   ├── eda_vaccination.ipynb         # Exploratory Data Analysis
│   └── sql_analysis.ipynb            # SQL queries and analysis
├── scripts/
│   ├── generate_random_data.py       # Generate synthetic datasets
│   └── data_cleaning.py              # Data cleaning pipeline
├── sql/
│   ├── schema.sql                    # Database schema
│   ├── queries_easy.sql              # Beginner-level queries
│   ├── queries_medium.sql            # Intermediate queries
│   └── queries_scenario.sql          # Business scenario queries
├── powerbi/
│   ├── README_PowerBI_Setup.md       # Power BI setup instructions
│   ├── DAX_Measures.txt              # DAX formulas
│   └── Dashboard_Specifications.md   # Dashboard design specs
├── .gitignore
└── README.md
```

## 📊 Datasets

### 1. Coverage Data (500,000 records)
- Vaccination coverage percentages by country, vaccine, and year
- Columns: country_code, vaccine_id, year, coverage_percentage, target_age_group, doses_administered

### 2. Incidence Rate Data (458,269 records)
- Disease incidence rates per 100,000 population
- Columns: country_code, disease_id, year, incidence_rate_per_100k, confirmed_cases, deaths

### 3. Reported Cases Data (498,051 records)
- Official reported disease cases and case metrics
- Columns: country_code, disease_id, year, reported_cases, case_fatality_rate, hospitalization_rate, recovery_rate

### 4. Vaccine Introduction Data (439,273 records)
- Vaccine introduction history and specifications
- Columns: country_code, vaccine_id, introduction_year, approval_year, target_age_group, storage_requirement, manufacturer

### 5. Vaccine Schedule Data (499,949 records)
- Vaccination schedule and completion metrics
- Columns: country_code, vaccine_id, year, dose_number, scheduled_age_months, administration_month, completion_rate, dropout_rate

## 🔍 Analysis Performed

### 1. Exploratory Data Analysis (EDA)
- **Distribution Analysis**: Coverage, incidence, and cases distributions
- **Regional Analysis**: Top countries by coverage and incidence
- **Vaccine Analysis**: Vaccine performance comparison
- **Time Series Analysis**: Trends over 2010-2023 period
- **Correlation Analysis**: Relationships between coverage, incidence, and cases

### 2. Key Findings
- Average vaccination coverage: 84.9% (ranging from 61-99.5%)
- Coverage vs Incidence correlation: 0.289 (moderate positive)
- Coverage vs Cases correlation: 0.074 (weak positive)
- Disease incidence rates: 0.526 per 100k average (0.01-100 range)
- Vaccine completion rates: 60-98% across countries and vaccines

### 3. Visualizations Created
- 4-panel coverage distribution analysis
- Disease incidence trends (2010-2023)
- Time series with trend lines and confidence intervals
- Correlation heatmaps
- Moving averages (2-year)
- Multi-country trend comparisons
- Geographic and disease-level breakdowns

## 🗄️ SQL Analysis

### Queries Included
1. **Basic Queries**: Table overview, row counts, data sampling
2. **Filtering & Sorting**: Top countries by coverage, filtered datasets
3. **Aggregation**: Yearly trends, disease-level statistics
4. **Join Operations**: Correlate coverage with incidence and cases
5. **Advanced Insights**: Vaccine dropout analysis, comprehensive statistics

### Sample Queries
```sql
-- Top 15 countries by average coverage
SELECT country_code, ROUND(AVG(coverage_percentage), 2) as avg_coverage
FROM coverage_cleaned
WHERE coverage_percentage > 0
GROUP BY country_code
ORDER BY avg_coverage DESC
LIMIT 15;

-- Yearly vaccination trends
SELECT 
    year,
    ROUND(AVG(coverage_percentage), 2) as avg_coverage,
    COUNT(*) as num_records
FROM coverage_cleaned
GROUP BY year
ORDER BY year DESC;
```

## 🎨 Power BI Dashboards

### Dashboard Components (To Be Created)
1. **KPI Cards**
   - Overall vaccination coverage
   - Total disease cases
   - Average incidence rate
   - Vaccine introduction count

2. **Line Charts**
   - Coverage trends over time
   - Disease incidence trends
   - Cases by year

3. **Bar Charts**
   - Top 10 countries by coverage
   - Top 10 vaccines by usage
   - Disease comparison

4. **Map Visual**
   - Geographic distribution of coverage
   - Incidence rate heatmap

5. **Matrix/Tables**
   - Country-vaccine-year breakdown
   - Detailed statistics

6. **Slicers**
   - Year filter (2010-2023)
   - Country selector (24 countries)
   - Vaccine filter (10 vaccines)
   - Disease filter (5 diseases)

## 🚀 Getting Started

### Prerequisites
- Python 3.8+
- Jupyter Notebook
- Power BI Desktop (for dashboard creation)
- Git

### Installation

1. **Clone Repository**
   ```bash
   git clone https://github.com/Lone09Rider/Vaccination-analysis-project.git
   cd Vaccination-analysis-project
   ```

2. **Create Virtual Environment**
   ```bash
   python -m venv .venv
   .venv\Scripts\activate
   ```

3. **Install Dependencies**
   ```bash
   pip install pandas numpy matplotlib seaborn plotly scipy jupyter
   ```

4. **Run Data Cleaning** (optional - cleaned data already included)
   ```bash
   python scripts/data_cleaning.py
   ```

5. **Open Jupyter Notebooks**
   ```bash
   jupyter notebook notebooks/eda_vaccination.ipynb
   ```

### Power BI Setup
1. Download Power BI Desktop from [powerbi.microsoft.com](https://powerbi.microsoft.com/desktop/)
2. Open the project folder
3. Connect to CSV files in `data/cleaned/`
4. Follow Power BI setup guide in `powerbi/README_PowerBI_Setup.md`

## 📈 Key Metrics & Statistics

| Metric | Value |
|--------|-------|
| Total Records | 2.4M+ |
| Time Period | 2010-2023 (14 years) |
| Countries | 24 |
| Vaccines | 10 |
| Diseases | 5 |
| Avg Coverage | 84.9% |
| Coverage Range | 61%-99.5% |
| Avg Incidence Rate | 0.533 per 100k |

## 📋 Data Quality

### Cleaning Process
- Removed incomplete records
- Normalized units (percentages, rates per 100k)
- Validated date formats
- Handled missing values
- Enforced data type consistency

### Retention Rates
- Coverage: 100% (500,000 → 500,000)
- Incidence: 91.7% (458,269 → 500,000)
- Cases: 99.6% (498,051 → 500,000)
- Vaccine Intro: 87.9% (439,273 → 500,000)
- Schedule: 99.9% (499,939 → 500,000)

## 🔄 Data Pipeline

```
Raw Data (CSV)
    ↓
Data Cleaning & Validation
    ↓
Cleaned Data (CSV)
    ↓
SQL Database / Power BI Import
    ↓
Analysis & Visualization
    ↓
Interactive Dashboards & Reports
```

## 📝 Notebooks Overview

### eda_vaccination.ipynb
- 39 cells covering complete EDA workflow
- Library imports and data loading
- Univariate analysis (distributions)
- Bivariate analysis (regional, vaccine, disease)
- Time series analysis (trends, moving averages)
- Correlation analysis with visualizations
- Statistical insights

### sql_analysis.ipynb
- 8 sections of SQL queries
- Database connection setup
- Query examples (SELECT, WHERE, GROUP BY, JOIN)
- Visualization of query results
- Advanced analysis with aggregations

## 🎓 Learning Outcomes

By working through this project, you'll learn:
- ✅ Data cleaning and preprocessing techniques
- ✅ Exploratory data analysis (EDA)
- ✅ SQL database queries and optimization
- ✅ Statistical analysis and correlation
- ✅ Time series analysis and forecasting
- ✅ Data visualization best practices
- ✅ Power BI dashboard creation
- ✅ Business intelligence and insights generation

## 📊 Visualization Examples

All visualizations include:
- Coverage distributions and trends
- Disease incidence patterns
- Case count variations
- Country and vaccine comparisons
- Correlation matrices
- Moving average analysis
- Time series with confidence intervals

## 🤝 Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a pull request

## 📄 License

This project is licensed under the MIT License - see LICENSE file for details

## 📧 Contact

**Project Owner**: Lone09Rider  
**GitHub**: [Lone09Rider](https://github.com/Lone09Rider)

## 🔗 Resources

- [Power BI Documentation](https://docs.microsoft.com/power-bi/)
- [Pandas Documentation](https://pandas.pydata.org/)
- [SQL Tutorial](https://www.w3schools.com/sql/)
- [Data Visualization Best Practices](https://www.interaction-design.org/literature/topics/data-visualization)

---

**Last Updated**: December 2025  
**Project Status**: ✅ Complete EDA & SQL Analysis | 🔄 Power BI Integration In Progress
