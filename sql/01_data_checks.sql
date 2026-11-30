-- Step 1: Checks on the raw data
-- Run after loading raw_reviews. Read-only checks (no tables created).
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- Reviews per app
-- ------------------------------------------------------------
SELECT app_name, COUNT(*) AS reviews
FROM fintech_reviews.raw_reviews
GROUP BY app_name;

-- ------------------------------------------------------------
-- Total rows vs unique review ids
-- ------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT review_id) AS unique_reviews
FROM fintech_reviews.raw_reviews;

-- ------------------------------------------------------------
-- Empty values
-- ------------------------------------------------------------
SELECT
  COUNTIF(review_text IS NULL) AS null_text,
  COUNTIF(TRIM(review_text) = '') AS blank_text,
  COUNTIF(rating IS NULL) AS null_rating,
  COUNTIF(review_date IS NULL) AS null_date,
  COUNTIF(app_version IS NULL) AS null_version,
  COUNTIF(developer_reply IS NULL) AS no_reply
FROM fintech_reviews.raw_reviews;

-- ------------------------------------------------------------
-- Column types
-- ------------------------------------------------------------
SELECT column_name, data_type
FROM fintech_reviews.INFORMATION_SCHEMA.COLUMNS
WHERE table_name = 'raw_reviews';

-- ------------------------------------------------------------
-- Rating counts
-- ------------------------------------------------------------
SELECT rating, COUNT(*) AS reviews
FROM fintech_reviews.raw_reviews
GROUP BY rating
ORDER BY rating;

-- ------------------------------------------------------------
-- Review length buckets
-- ------------------------------------------------------------
SELECT
  CASE
    WHEN LENGTH(TRIM(review_text)) < 5 THEN '1. under 5 characters'
    WHEN LENGTH(TRIM(review_text)) < 20 THEN '2. 5 to 19'
    WHEN LENGTH(TRIM(review_text)) < 100 THEN '3. 20 to 99'
    ELSE '4. 100 or more'
  END AS length_group,
  COUNT(*) AS reviews
FROM fintech_reviews.raw_reviews
GROUP BY length_group
ORDER BY length_group;

-- ------------------------------------------------------------
-- Most repeated texts
-- ------------------------------------------------------------
SELECT review_text, COUNT(*) AS times_posted
FROM fintech_reviews.raw_reviews
GROUP BY review_text
HAVING COUNT(*) > 50
ORDER BY times_posted DESC
LIMIT 20;

-- ------------------------------------------------------------
-- Date range and reply-before-review check
-- ------------------------------------------------------------
SELECT
  MIN(review_date) AS oldest,
  MAX(review_date) AS newest,
  COUNTIF(reply_date < review_date) AS reply_before_review
FROM fintech_reviews.raw_reviews;

-- ------------------------------------------------------------
-- Reply rate per app
-- ------------------------------------------------------------
SELECT
  app_name,
  COUNT(*) AS reviews,
  COUNTIF(developer_reply IS NOT NULL) AS with_reply,
  ROUND(COUNTIF(developer_reply IS NOT NULL) / COUNT(*) * 100, 1) AS reply_percent
FROM fintech_reviews.raw_reviews
GROUP BY app_name;
