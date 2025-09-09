# Tech Layoffs SQL Cleaning Project (PostgreSQL)

## Project Overview
This project demonstrates **SQL data cleaning and exploration** on a global tech layoffs dataset using **PostgreSQL**.  

It showcases skills in:  
- Inspecting and understanding raw datasets  
- Cleaning inconsistent or missing data  
- Deduplicating records  
- Converting text/percentage columns to numeric  
- Creating **summary views** for analysis and visualization  

This project is perfect for demonstrating **data preparation and SQL proficiency** to recruiters or potential employers.  

---

## Project Structure
```text
layoffs-postgresql-cleaning-project/
├─ sql_scripts/
│   ├─ 01_clean_staging.sql       # Initial data cleaning
│   ├─ 02_numeric_columns.sql     # Converting percentages/text to numeric
│   ├─ 03_deduplication.sql       # Removing duplicates
│   └─ 04_final_clean_table.sql   # Final clean table and summary views
├─ data/
│   ├─ raw_layoffs.csv            # Original dataset
│   └─ clean_layoffs.csv          # Cleaned dataset ready for analysis
├─ README.md

## Data Cleaning Steps

- Trim and standardize text fields
- Normalize missing or blank values
- Convert percentage columns to numeric
- Fill missing industries based on company + location
- Remove rows with no layoff information
- Deduplicate records across key columns
- Create a final clean table: `layoffs_clean`

## Summary Views

- `v_layoffs_monthly`: Total layoffs aggregated by month
- `v_top_companies`: Companies with the highest layoffs

> These views are ready for quick analysis or visualization in Tableau, Power BI, or Excel.

## How to Use

1. Load the raw CSV into PostgreSQL as a staging table.
2. Run the SQL scripts in order to clean and prepare the data.
3. Access the final table (`layoffs_clean`) and summary views (`v_layoffs_monthly`, `v_top_companies`) for analysis or export to CSV.

## Key Skills Demonstrated

- SQL data cleaning and transformation
- Handling missing and inconsistent data
- Deduplication strategies
- Creating aggregated summary views for analytics
- Preparing datasets for business intelligence tools
