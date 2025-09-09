-- Fresh staging table from the current raw data
CREATE TABLE layoffs (
    company TEXT,
    location TEXT,
    industry TEXT,
    total_laid_off NUMERIC,
    percentage_laid_off TEXT,
    date TEXT,
    stage TEXT,
    country TEXT,
    funds_raised_millions NUMERIC
);

SELECT COUNT(*) FROM layoffs;

SELECT * FROM layoffs LIMIT 10;

CREATE TABLE layoffs_staging AS
SELECT * FROM layoffs;


-- Count how many rows are in the table
SELECT COUNT(*) FROM layoffs_staging;

-- Peek at the first few rows
SELECT * FROM layoffs_staging LIMIT 5;

ALTER TABLE layoffs_staging ADD COLUMN id SERIAL PRIMARY KEY;

-- Step 0: Inspect data before updates

-- 0a: Check for leading/trailing whitespace
SELECT company, location, industry, stage, country
FROM layoffs_staging
WHERE company LIKE ' %' OR company LIKE '% '
   OR location LIKE ' %' OR location LIKE '% '
   OR industry LIKE ' %' OR industry LIKE '% '
   OR stage LIKE ' %' OR stage LIKE '% '
   OR country LIKE ' %' OR country LIKE '% ';

-- 0b: Check for blank or NULL industry
SELECT * 
FROM layoffs_staging
WHERE industry IS NULL OR industry = '';

-- 0c: Spot duplicates
SELECT company, location, industry, date, stage, country, COUNT(*) AS dup_count
FROM layoffs_staging
GROUP BY company, location, industry, date, stage, country
HAVING COUNT(*) > 1;

-- 0d: Check rows with missing layoff info
SELECT *
FROM layoffs_staging
WHERE total_laid_off IS NULL
  AND (percentage_laid_off IS NULL OR percentage_laid_off = '');

-- Step 1: Trim whitespace and standardize blanks
UPDATE layoffs_staging
SET company  = TRIM(company),
    location = TRIM(location),
    industry = NULLIF(TRIM(industry), ''),           
    stage    = TRIM(stage),
    country  = TRIM(country);

-- Step 2: Fix country quirks 
UPDATE layoffs_staging
SET country = TRIM(TRAILING '.' FROM country)
WHERE country LIKE 'United States%';

-- Step 3: Normalize industry names
UPDATE layoffs_staging
SET industry = 'Crypto'
WHERE industry ILIKE 'Crypto%';

-- Step 4: Remove rows with no layoff info
DELETE FROM layoffs_staging
WHERE total_laid_off IS NULL
  AND (percentage_laid_off IS NULL OR percentage_laid_off = '');

-- Step 5: De-duplicate rows using ROW_NUMBER
WITH dupe AS (
    SELECT ctid AS row_id,
           ROW_NUMBER() OVER (
             PARTITION BY company, location, industry, date, stage, country,
                          total_laid_off, funds_raised_millions
             ORDER BY ctid
           ) AS rn
    FROM layoffs_staging
)
DELETE FROM layoffs_staging s
USING dupe d
WHERE s.ctid = d.row_id AND d.rn > 1;

-- Step 6: Check results
SELECT COUNT(*) AS total_rows FROM layoffs_staging;

SELECT company, location, industry, date, stage, country, COUNT(*) AS dup_count
FROM layoffs_staging
GROUP BY company, location, industry, date, stage, country
HAVING COUNT(*) > 1;

-- Step 6: Check final row counts
-- ================================
SELECT COUNT(*) AS total_rows FROM layoffs_staging;

-- Step 6a: Check for remaining duplicates
SELECT company, location, industry, date, stage, country, COUNT(*) AS dup_count
FROM layoffs_staging
GROUP BY company, location, industry, date, stage, country
HAVING COUNT(*) > 1;

-- Step 6b: Quick view of the percentage_laid_off_num column
ALTER TABLE layoffs_staging
ADD COLUMN IF NOT EXISTS percentage_laid_off_num NUMERIC;

UPDATE layoffs_staging
SET percentage_laid_off_num =
    CASE
        WHEN percentage_laid_off::TEXT ~ '%$'
            THEN NULLIF(REPLACE(percentage_laid_off::TEXT, '%', ''), '')::NUMERIC / 100.0
        WHEN percentage_laid_off::TEXT ~ '^[0-9]*\.?[0-9]+$'
            THEN percentage_laid_off::NUMERIC
        ELSE NULL
    END;

SELECT company, total_laid_off, percentage_laid_off, percentage_laid_off_num
FROM layoffs_staging
ORDER BY date DESC
LIMIT 20;

-- Step 6c: Check missing industries after filling
SELECT *
FROM layoffs_staging
WHERE industry IS NULL
LIMIT 20;

-- Step 6d: Inspect distinct dates
SELECT DISTINCT date
FROM layoffs_staging
ORDER BY date
LIMIT 20;

-- Step 6e: Summary statistics 
SELECT
    COUNT(*) AS total_rows,
    COUNT(total_laid_off) AS rows_with_total_laid_off,
    COUNT(percentage_laid_off_num) AS rows_with_percentage,
    COUNT(industry) AS rows_with_industry
FROM layoffs_staging;

-- Step 0: Create final clean table

CREATE TABLE layoffs_clean AS
SELECT
    company,
    location,
    industry,
    total_laid_off,
    percentage_laid_off_num AS percentage_laid_off,
    date,
    stage,
    country,
    funds_raised_millions
FROM layoffs_staging;

-- Add indexes for performance
CREATE INDEX ON layoffs_clean (company);
CREATE INDEX ON layoffs_clean (country);
CREATE INDEX ON layoffs_clean (industry);
CREATE INDEX ON layoffs_clean (date);

-- Step 1: Row counts by stage
SELECT 'raw' AS step, COUNT(*) FROM public.layoffs
UNION ALL

SELECT 'staging', COUNT(*) FROM layoffs_staging
UNION ALL

SELECT 'clean', COUNT(*)
FROM layoffs_clean;

-- Step 2: Spot-check first rows
SELECT *
FROM layoffs_clean LIMIT 10;

-- Step 3: Sanity check report
-- Overall counts, NULLs, min/max percentages
SELECT 'Total rows' AS metric, COUNT(*) AS value
FROM layoffs_clean
UNION ALL

SELECT 'NULL companies', COUNT(*)
FROM layoffs_clean WHERE company IS NULL
UNION ALL

SELECT 'NULL dates', COUNT(*)
FROM layoffs_clean WHERE date IS NULL
UNION ALL

SELECT 'Min percentage_laid_off', MIN(percentage_laid_off) 
FROM layoffs_clean
UNION ALL

SELECT 'Max percentage_laid_off', MAX(percentage_laid_off)
FROM layoffs_clean;

-- summary counts for key columns
SELECT
    COUNT(*) AS total_rows,
    COUNT(total_laid_off) AS rows_with_total_laid_off,
    COUNT(percentage_laid_off) AS rows_with_percentage,
    COUNT(industry) AS rows_with_industry
FROM layoffs_clean;

-- Step 4: Monthly layoffs trend view
SELECT date, 
       CASE 
           WHEN date ~ '^\d{4}-\d{2}-\d{2}$' THEN date::DATE
           ELSE NULL
       END AS date_cast
FROM layoffs_clean
LIMIT 20;

-- Monthly layoffs table
CREATE TABLE layoffs_monthly AS
SELECT date_trunc('month', date::DATE) AS month,
       SUM(COALESCE(total_laid_off, 0)) AS laid_off
FROM layoffs_clean
WHERE date IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- Top companies table
CREATE TABLE top_companies AS
SELECT company,
       SUM(COALESCE(total_laid_off, 0)) AS total_laid_off
FROM layoffs_clean
GROUP BY company
ORDER BY total_laid_off DESC;

-- Last 10 months of layoffs
SELECT *
FROM layoffs_monthly
ORDER BY month DESC
LIMIT 10;

-- Top 10 companies by layoffs
SELECT *
FROM top_companies
ORDER BY total_laid_off DESC
LIMIT 10;
