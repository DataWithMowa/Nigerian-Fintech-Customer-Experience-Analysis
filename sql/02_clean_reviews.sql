-- Step 2: Build clean_reviews
-- Creates fintech_reviews.clean_reviews (helper columns: length, language script, unhappy flag, reply time).
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- Create clean_reviews
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE fintech_reviews.clean_reviews AS
SELECT
  review_id,
  app_name,
  TRIM(review_text) AS review_text,
  rating,
  review_date,
  DATE_TRUNC(DATE(review_date), MONTH) AS review_month,
  thumbs_up_count,
  COALESCE(app_version, 'unknown') AS app_version,
  developer_reply,
  reply_date,

  -- helper columns
  LENGTH(TRIM(review_text)) AS text_length,
  ARRAY_LENGTH(SPLIT(TRIM(review_text), ' ')) AS word_count,
  LENGTH(TRIM(review_text)) >= 20 AS is_long_enough,
  REGEXP_CONTAINS(review_text, r'[^\p{Latin}\p{Common}\p{Inherited}]') AS has_non_latin_script,
  rating <= 2 AS is_unhappy,
  developer_reply IS NOT NULL AS has_reply,

  -- reply time, only when the dates make sense
  CASE
    WHEN reply_date IS NOT NULL AND reply_date >= review_date
    THEN TIMESTAMP_DIFF(reply_date, review_date, HOUR)
  END AS reply_hours
FROM fintech_reviews.raw_reviews
WHERE review_text IS NOT NULL
  AND TRIM(review_text) != '';

-- ------------------------------------------------------------
-- Check the cleaned table
-- ------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNTIF(is_long_enough) AS long_enough,
  COUNTIF(has_non_latin_script) AS non_latin,
  COUNTIF(is_unhappy) AS unhappy,
  COUNTIF(has_reply AND reply_hours IS NULL) AS bad_reply_dates
FROM fintech_reviews.clean_reviews;

-- ------------------------------------------------------------
-- Repeated long texts (copy-paste check)
-- ------------------------------------------------------------
SELECT
  LOWER(TRIM(review_text)) AS text_lower,
  COUNT(*) AS times_posted,
  COUNT(DISTINCT app_name) AS apps
FROM fintech_reviews.clean_reviews
WHERE text_length >= 50
GROUP BY text_lower
HAVING COUNT(*) >= 3
ORDER BY times_posted DESC
LIMIT 20;

-- ------------------------------------------------------------
-- Missing app versions by month
-- ------------------------------------------------------------
SELECT
  app_name,
  review_month,
  COUNTIF(app_version = 'unknown') AS no_version,
  COUNT(*) AS reviews
FROM fintech_reviews.clean_reviews
GROUP BY app_name, review_month
ORDER BY app_name, review_month;

-- ------------------------------------------------------------
-- Top words in unhappy reviews (before writing rules)
-- ------------------------------------------------------------
WITH words AS (
  SELECT word
  FROM fintech_reviews.clean_reviews,
       UNNEST(REGEXP_EXTRACT_ALL(LOWER(review_text), r'[a-z]{3,}')) AS word
  WHERE is_unhappy
    AND is_long_enough
    AND NOT has_non_latin_script
)
SELECT word, COUNT(*) AS times_used
FROM words
WHERE word NOT IN (
  'the','and','you','this','that','for','not','with','have','has','are','was',
  'but','its','can','from','all','get','just','your','they','when','what','will',
  'been','one','out','then','very','than','don','dont','too','more','any','how',
  'who','why','i','me','my','app','even','only','also','still','there','their',
  'because','after','before','about','would','should','could','nothing','which'
)
GROUP BY word
ORDER BY times_used DESC
LIMIT 100;
