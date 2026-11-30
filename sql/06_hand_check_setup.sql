-- Step 6: Hand-label check (reviews 1-100 = tuning set)
-- Draws 200 reviews with a fixed order, then scores the rules against labels written by hand. hand_labels (n, review_id, my_label) was loaded from the analyst's own labelling file.
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- Create hand_sample (200 reviews, fixed order)
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE fintech_reviews.hand_sample AS
WITH ranked AS (
  SELECT review_id,
         ROW_NUMBER() OVER (ORDER BY FARM_FINGERPRINT(review_id)) AS n
  FROM fintech_reviews.rule_labels_v2
  WHERE rating <= 3
),
picked AS (
  SELECT review_id, n FROM ranked WHERE n <= 200
)
SELECT p.n, c.review_id, c.review_text
FROM picked AS p
JOIN fintech_reviews.clean_reviews AS c USING (review_id)
ORDER BY p.n;

-- ------------------------------------------------------------
-- Label counts
-- ------------------------------------------------------------
SELECT my_label, COUNT(*) AS reviews
FROM fintech_reviews.hand_labels
GROUP BY my_label
ORDER BY reviews DESC;

-- ------------------------------------------------------------
-- Score v2 on reviews 1-100
-- ------------------------------------------------------------
SELECT
  COUNT(*) AS reviews,
  COUNTIF(r.primary_label = LOWER(TRIM(h.my_label))) AS agreed,
  ROUND(COUNTIF(r.primary_label = LOWER(TRIM(h.my_label))) / COUNT(*) * 100, 1) AS accuracy_percent
FROM fintech_reviews.hand_labels AS h
JOIN fintech_reviews.rule_labels_v2 AS r USING (review_id)
WHERE h.n <= 100;

-- ------------------------------------------------------------
-- Mix-up table: hand label vs rule label
-- ------------------------------------------------------------
SELECT
  LOWER(TRIM(h.my_label)) AS my_label,
  r.primary_label AS rule_label,
  COUNT(*) AS reviews
FROM fintech_reviews.hand_labels AS h
JOIN fintech_reviews.rule_labels_v2 AS r USING (review_id)
WHERE h.n <= 100
  AND r.primary_label != LOWER(TRIM(h.my_label))
GROUP BY my_label, rule_label
ORDER BY reviews DESC;

-- ------------------------------------------------------------
-- List of misses (prints review text)
-- ------------------------------------------------------------
SELECT
  h.n,
  LOWER(TRIM(h.my_label)) AS my_label,
  r.primary_label AS rule_label,
  s.review_text
FROM fintech_reviews.hand_labels AS h
JOIN fintech_reviews.rule_labels_v2 AS r USING (review_id)
JOIN fintech_reviews.hand_sample AS s USING (review_id)
WHERE h.n <= 100
  AND r.primary_label != LOWER(TRIM(h.my_label))
ORDER BY h.n;
