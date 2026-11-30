-- Step 8: Accuracy of the rules
-- Reviews 1-100 were used for tuning. Reviews 101-200 are the final test (v3 scored 90% on the tuning set but about 61% on the final test: overfitting, reported honestly). Broad groups scored about 69%.
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- Score v3 on reviews 1-100 (tuning set)
-- ------------------------------------------------------------
SELECT
  COUNT(*) AS reviews,
  COUNTIF(r.primary_label = LOWER(TRIM(h.my_label))) AS agreed,
  ROUND(COUNTIF(r.primary_label = LOWER(TRIM(h.my_label))) / COUNT(*) * 100, 1) AS accuracy_percent
FROM fintech_reviews.hand_labels AS h
JOIN fintech_reviews.rule_labels_v3 AS r USING (review_id)
WHERE h.n <= 100;

-- ------------------------------------------------------------
-- v2 vs v3 on reviews 101-200 (final test)
-- ------------------------------------------------------------
SELECT
  'rules v2' AS version,
  COUNT(*) AS reviews,
  COUNTIF(r.primary_label = LOWER(TRIM(h.my_label))) AS agreed,
  ROUND(COUNTIF(r.primary_label = LOWER(TRIM(h.my_label))) / COUNT(*) * 100, 1) AS accuracy_percent
FROM fintech_reviews.hand_labels AS h
JOIN fintech_reviews.rule_labels_v2 AS r USING (review_id)
WHERE h.n > 100
UNION ALL
SELECT
  'rules v3',
  COUNT(*),
  COUNTIF(r.primary_label = LOWER(TRIM(h.my_label))),
  ROUND(COUNTIF(r.primary_label = LOWER(TRIM(h.my_label))) / COUNT(*) * 100, 1)
FROM fintech_reviews.hand_labels AS h
JOIN fintech_reviews.rule_labels_v3 AS r USING (review_id)
WHERE h.n > 100;

-- ------------------------------------------------------------
-- Agreement by broad group (final test)
-- ------------------------------------------------------------
WITH map AS (
  SELECT 'failed_transaction' AS label, 'money_and_transfers' AS grp UNION ALL
  SELECT 'missing_money', 'money_and_transfers' UNION ALL
  SELECT 'unwanted_deductions', 'money_and_transfers' UNION ALL
  SELECT 'charges', 'money_and_transfers' UNION ALL
  SELECT 'card_issues', 'money_and_transfers' UNION ALL
  SELECT 'loan_issues', 'loans' UNION ALL
  SELECT 'app_access', 'app_and_access' UNION ALL
  SELECT 'verification_kyc', 'app_and_access' UNION ALL
  SELECT 'ads_notifications', 'app_and_access' UNION ALL
  SELECT 'account_restriction', 'account_support_trust' UNION ALL
  SELECT 'fraud_security', 'account_support_trust' UNION ALL
  SELECT 'poor_support', 'account_support_trust' UNION ALL
  SELECT 'feature_request', 'feature_request' UNION ALL
  SELECT 'general_dissatisfaction', 'no_specific_problem' UNION ALL
  SELECT 'positive_text', 'positive_text' UNION ALL
  SELECT 'other', 'other'
)
SELECT
  COUNT(*) AS reviews,
  COUNTIF(m1.grp = m2.grp) AS agreed,
  ROUND(COUNTIF(m1.grp = m2.grp) / COUNT(*) * 100, 1) AS accuracy_percent
FROM fintech_reviews.hand_labels AS h
JOIN fintech_reviews.rule_labels_v3 AS r USING (review_id)
JOIN map AS m1 ON m1.label = LOWER(TRIM(h.my_label))
JOIN map AS m2 ON m2.label = r.primary_label
WHERE h.n > 100;

-- ------------------------------------------------------------
-- Per-tag precision (final test)
-- ------------------------------------------------------------
SELECT
  r.primary_label AS rule_tag,
  COUNT(*) AS tagged,
  COUNTIF(r.primary_label = LOWER(TRIM(h.my_label))) AS correct,
  ROUND(COUNTIF(r.primary_label = LOWER(TRIM(h.my_label))) / COUNT(*) * 100, 1) AS precision_percent
FROM fintech_reviews.hand_labels AS h
JOIN fintech_reviews.rule_labels_v3 AS r USING (review_id)
WHERE h.n > 100
GROUP BY rule_tag
ORDER BY tagged DESC;
