-- Step 4: Wrong-star reviews and developer replies
-- Finds reviews where the text and star rating disagree, and classifies developer replies. Privacy: does not output reply text.
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- Create reply_types
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE fintech_reviews.reply_types AS
SELECT
  review_id,
  app_name,
  rating,
  CASE
    WHEN developer_reply IS NULL THEN 'no_reply'
    WHEN REGEXP_CONTAINS(developer_reply, r"(?i)does not reflect your rating") THEN 'rating_mismatch'
    WHEN REGEXP_CONTAINS(developer_reply, r"(?i)not satisfied with our service") THEN 'not_satisfied'
    WHEN REGEXP_CONTAINS(developer_reply, r"(?i)sorry for the inconvenience") THEN 'apology'
    ELSE 'other_reply'
  END AS reply_type
FROM fintech_reviews.clean_reviews;

-- ------------------------------------------------------------
-- Reply says rating does not match, by app
-- ------------------------------------------------------------
SELECT
  app_name,
  COUNTIF(rating <= 2) AS low_star_reviews,
  COUNTIF(rating <= 2 AND reply_type = 'rating_mismatch') AS marked_mismatch,
  ROUND(COUNTIF(rating <= 2 AND reply_type = 'rating_mismatch')
        / COUNTIF(rating <= 2) * 100, 1) AS mismatch_percent
FROM fintech_reviews.reply_types
GROUP BY app_name
ORDER BY mismatch_percent DESC;

-- ------------------------------------------------------------
-- Short positive texts: rating counts
-- ------------------------------------------------------------
SELECT rating, COUNT(*) AS reviews
FROM fintech_reviews.clean_reviews
WHERE LOWER(TRIM(review_text)) IN
  ('good','very good','nice','great','excellent','best','love it','reliable','fast','nice app','good app')
GROUP BY rating
ORDER BY rating;

-- ------------------------------------------------------------
-- Short positive texts with 1-2 stars, by app
-- ------------------------------------------------------------
SELECT app_name, COUNT(*) AS positive_low_star_reviews
FROM fintech_reviews.clean_reviews
WHERE rating <= 2
  AND LOWER(TRIM(review_text)) IN
  ('good','very good','nice','great','excellent','best','love it','reliable','fast','nice app','good app')
GROUP BY app_name
ORDER BY positive_low_star_reviews DESC;

-- ------------------------------------------------------------
-- Reply rate by app and rating
-- ------------------------------------------------------------
SELECT
  app_name,
  rating,
  COUNT(*) AS reviews,
  ROUND(COUNTIF(has_reply) / COUNT(*) * 100, 1) AS reply_percent
FROM fintech_reviews.clean_reviews
GROUP BY app_name, rating
ORDER BY app_name, rating;
