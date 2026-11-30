-- Step 10: BigQuery ML model (unhappy vs not unhappy)
-- Logistic regression on words and word pairs. 80/20 split by FARM_FINGERPRINT. 3-star reviews excluded. App names removed from text. Model B (trained without suspected wrong-star reviews) is the final model. Models expire with the sandbox: re-run this file to rebuild.
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- Create model_data (train/test split)
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE fintech_reviews.model_data AS
SELECT
  r.review_id,
  r.rating,
  IF(r.rating <= 2, 1, 0) AS unhappy,
  (r.rating <= 2 AND r.primary_label = 'positive_text') AS wrong_star_suspect,
  IF(ABS(MOD(FARM_FINGERPRINT(r.review_id), 10)) < 8, 'train', 'test') AS split,
  TRIM(
    REGEXP_REPLACE(
      REGEXP_REPLACE(
        REGEXP_REPLACE(
          LOWER(c.review_text),
          r'opay|o pay|palmpay|palm pay|moniepoint|monie point|kuda|fairmoney|fair money', ' '),
        r'[^a-z\s]', ' '),
      r'\s+', ' ')
  ) AS clean_text
FROM fintech_reviews.rule_labels_v3 AS r
JOIN (
  SELECT review_id, review_text
  FROM fintech_reviews.clean_reviews
) AS c USING (review_id)
WHERE r.rating != 3;

-- ------------------------------------------------------------
-- Check the split
-- ------------------------------------------------------------
SELECT
  split,
  unhappy,
  wrong_star_suspect,
  COUNT(*) AS reviews
FROM fintech_reviews.model_data
GROUP BY split, unhappy, wrong_star_suspect
ORDER BY split, unhappy, wrong_star_suspect;

-- ------------------------------------------------------------
-- Train model A (all reviews)
-- ------------------------------------------------------------
CREATE OR REPLACE MODEL fintech_reviews.unhappy_model_a
OPTIONS (
  model_type = 'LOGISTIC_REG',
  input_label_cols = ['unhappy'],
  auto_class_weights = TRUE,
  data_split_method = 'NO_SPLIT'
) AS
SELECT
  unhappy,
  ML.NGRAMS(REGEXP_EXTRACT_ALL(clean_text, r'[a-z]+'), [1, 2]) AS ngrams
FROM fintech_reviews.model_data
WHERE split = 'train'
  AND LENGTH(clean_text) > 0;

-- ------------------------------------------------------------
-- Score model A on the full test set
-- ------------------------------------------------------------
SELECT
  ROUND(precision, 3) AS precision,
  ROUND(recall, 3) AS recall,
  ROUND(f1_score, 3) AS f1,
  ROUND(accuracy, 3) AS accuracy,
  ROUND(roc_auc, 3) AS roc_auc
FROM ML.EVALUATE(
  MODEL fintech_reviews.unhappy_model_a,
  (
    SELECT
      unhappy,
      ML.NGRAMS(REGEXP_EXTRACT_ALL(clean_text, r'[a-z]+'), [1, 2]) AS ngrams
    FROM fintech_reviews.model_data
    WHERE split = 'test'
      AND LENGTH(clean_text) > 0
  )
);

-- ------------------------------------------------------------
-- Train model B (without wrong-star reviews)
-- ------------------------------------------------------------
CREATE OR REPLACE MODEL fintech_reviews.unhappy_model_b
OPTIONS (
  model_type = 'LOGISTIC_REG',
  input_label_cols = ['unhappy'],
  auto_class_weights = TRUE,
  data_split_method = 'NO_SPLIT'
) AS
SELECT
  unhappy,
  ML.NGRAMS(REGEXP_EXTRACT_ALL(clean_text, r'[a-z]+'), [1, 2]) AS ngrams
FROM fintech_reviews.model_data
WHERE split = 'train'
  AND wrong_star_suspect = FALSE
  AND LENGTH(clean_text) > 0;

-- ------------------------------------------------------------
-- Compare A and B on the clean test set
-- ------------------------------------------------------------
SELECT 'A: trained on all' AS model,
  ROUND(precision, 3) AS precision, ROUND(recall, 3) AS recall,
  ROUND(f1_score, 3) AS f1, ROUND(roc_auc, 3) AS roc_auc
FROM ML.EVALUATE(
  MODEL fintech_reviews.unhappy_model_a,
  (SELECT unhappy, ML.NGRAMS(REGEXP_EXTRACT_ALL(clean_text, r'[a-z]+'), [1, 2]) AS ngrams
   FROM fintech_reviews.model_data
   WHERE split = 'test' AND wrong_star_suspect = FALSE AND LENGTH(clean_text) > 0))
UNION ALL
SELECT 'B: trained without wrong-star',
  ROUND(precision, 3), ROUND(recall, 3), ROUND(f1_score, 3), ROUND(roc_auc, 3)
FROM ML.EVALUATE(
  MODEL fintech_reviews.unhappy_model_b,
  (SELECT unhappy, ML.NGRAMS(REGEXP_EXTRACT_ALL(clean_text, r'[a-z]+'), [1, 2]) AS ngrams
   FROM fintech_reviews.model_data
   WHERE split = 'test' AND wrong_star_suspect = FALSE AND LENGTH(clean_text) > 0));

-- ------------------------------------------------------------
-- Score model B on the full test set
-- ------------------------------------------------------------
SELECT
  ROUND(precision, 3) AS precision,
  ROUND(recall, 3) AS recall,
  ROUND(f1_score, 3) AS f1,
  ROUND(accuracy, 3) AS accuracy,
  ROUND(roc_auc, 3) AS roc_auc
FROM ML.EVALUATE(
  MODEL fintech_reviews.unhappy_model_b,
  (
    SELECT
      unhappy,
      ML.NGRAMS(REGEXP_EXTRACT_ALL(clean_text, r'[a-z]+'), [1, 2]) AS ngrams
    FROM fintech_reviews.model_data
    WHERE split = 'test'
      AND LENGTH(clean_text) > 0
  )
);

-- ------------------------------------------------------------
-- Model weights (NOT used: rare word pairs gave noisy results)
-- ------------------------------------------------------------
SELECT
  c.category AS word,
  ROUND(c.weight, 2) AS weight
FROM ML.WEIGHTS(MODEL fintech_reviews.unhappy_model_b),
  UNNEST(category_weights) AS c
WHERE processed_input = 'ngrams'
ORDER BY c.weight DESC
LIMIT 40;

-- ------------------------------------------------------------
-- Warning words by plain SQL count
-- ------------------------------------------------------------
WITH review_words AS (
  SELECT
    unhappy,
    word
  FROM fintech_reviews.model_data,
    UNNEST(ARRAY(
      SELECT DISTINCT w
      FROM UNNEST(SPLIT(clean_text, ' ')) AS w
      WHERE LENGTH(w) >= 3
    )) AS word
  WHERE split = 'train'
    AND wrong_star_suspect = FALSE
)
SELECT
  word,
  COUNT(*) AS reviews_with_word,
  COUNTIF(unhappy = 1) AS in_unhappy_reviews,
  ROUND(SAFE_DIVIDE(COUNTIF(unhappy = 1), COUNT(*)), 2) AS unhappy_share
FROM review_words
GROUP BY word
HAVING COUNT(*) >= 100
ORDER BY unhappy_share DESC
LIMIT 40;

-- ------------------------------------------------------------
-- Insurance mentions by app
-- ------------------------------------------------------------
SELECT
  r.app_name,
  COUNT(*) AS reviews_with_insurance,
  COUNTIF(m.unhappy = 1) AS unhappy
FROM fintech_reviews.model_data AS m
JOIN (
  SELECT review_id, app_name
  FROM fintech_reviews.rule_labels_v3
) AS r USING (review_id)
WHERE REGEXP_CONTAINS(m.clean_text, r'\binsurance\b')
GROUP BY r.app_name
ORDER BY reviews_with_insurance DESC;

-- ------------------------------------------------------------
-- Palmpay insurance reading list (prints review text)
-- ------------------------------------------------------------
SELECT
  DATE(c.review_date) AS review_day,
  c.rating,
  c.review_text
FROM (
  SELECT review_id, review_date, rating, review_text
  FROM fintech_reviews.clean_reviews
  WHERE app_name = 'Palmpay'
    AND rating <= 2
    AND REGEXP_CONTAINS(LOWER(review_text), r'insurance')
) AS c
ORDER BY FARM_FINGERPRINT(c.review_text)
LIMIT 25;
