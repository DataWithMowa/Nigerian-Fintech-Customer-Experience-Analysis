-- Step 9: Analysis
-- Rates, complaint groups, monthly trend, Kuda, replies, versions, Moniepoint, bad days. Blocks that print review text (Kuda reading, Moniepoint reading, spike-day reading): use for reading only, do not publish output.
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- Analysis 1: unhappy rate by app (raw and adjusted)
-- ------------------------------------------------------------
SELECT
  app_name,
  COUNT(*) AS reviews,
  COUNTIF(rating <= 2) AS unhappy,
  ROUND(COUNTIF(rating <= 2) / COUNT(*) * 100, 1) AS unhappy_rate_pct,
  COUNTIF(rating <= 2 AND primary_label != 'positive_text') AS unhappy_after_removing_wrong_stars,
  ROUND(COUNTIF(rating <= 2 AND primary_label != 'positive_text') / COUNT(*) * 100, 1) AS adjusted_rate_pct
FROM fintech_reviews.rule_labels_v3
GROUP BY app_name
ORDER BY adjusted_rate_pct DESC;

-- ------------------------------------------------------------
-- Analysis 2: complaint groups per 100 reviews and share of complaints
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
  SELECT 'other', 'other'
),
app_totals AS (
  SELECT app_name, COUNT(*) AS app_reviews
  FROM fintech_reviews.rule_labels_v3
  GROUP BY app_name
),
complaints AS (
  SELECT r.app_name, m.grp, COUNT(*) AS complaints
  FROM fintech_reviews.rule_labels_v3 AS r
  JOIN map AS m ON m.label = r.primary_label
  WHERE r.rating <= 2
    AND r.primary_label != 'positive_text'
  GROUP BY r.app_name, m.grp
)
SELECT
  c.app_name,
  c.grp,
  c.complaints,
  ROUND(c.complaints / t.app_reviews * 100, 1) AS per_100_reviews,
  ROUND(c.complaints / SUM(c.complaints) OVER (PARTITION BY c.app_name) * 100, 1) AS share_of_app_complaints_pct
FROM complaints AS c
JOIN app_totals AS t USING (app_name)
ORDER BY c.app_name, c.complaints DESC;

-- ------------------------------------------------------------
-- Analysis 3: unhappy rate by app and month
-- ------------------------------------------------------------
SELECT
  r.app_name,
  m.review_month,
  COUNT(*) AS reviews,
  COUNTIF(r.rating <= 2 AND r.primary_label != 'positive_text') AS unhappy,
  ROUND(COUNTIF(r.rating <= 2 AND r.primary_label != 'positive_text') / COUNT(*) * 100, 1) AS adjusted_rate_pct
FROM fintech_reviews.rule_labels_v3 AS r
JOIN (
  SELECT review_id, review_month
  FROM fintech_reviews.clean_reviews
) AS m USING (review_id)
GROUP BY r.app_name, m.review_month
ORDER BY r.app_name, m.review_month;

-- ------------------------------------------------------------
-- Analysis 4: Kuda and Moniepoint, late Sep-Oct vs earlier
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
  SELECT 'other', 'other'
),
months AS (
  SELECT review_id, review_month
  FROM fintech_reviews.clean_reviews
),
period_totals AS (
  SELECT
    r.app_name,
    IF(m.review_month >= DATE '2026-09-01', 'late_sep_oct', 'early_nov_to_aug') AS period,
    COUNT(*) AS period_reviews
  FROM fintech_reviews.rule_labels_v3 AS r
  JOIN months AS m USING (review_id)
  WHERE r.app_name IN ('Kuda', 'Moniepoint')
  GROUP BY 1, 2
),
complaints AS (
  SELECT
    r.app_name,
    IF(m.review_month >= DATE '2026-09-01', 'late_sep_oct', 'early_nov_to_aug') AS period,
    g.grp,
    COUNT(*) AS complaints
  FROM fintech_reviews.rule_labels_v3 AS r
  JOIN months AS m USING (review_id)
  JOIN map AS g ON g.label = r.primary_label
  WHERE r.app_name IN ('Kuda', 'Moniepoint')
    AND r.rating <= 2
    AND r.primary_label != 'positive_text'
  GROUP BY 1, 2, 3
)
SELECT
  c.app_name,
  c.grp,
  c.period,
  c.complaints,
  ROUND(c.complaints / t.period_reviews * 100, 1) AS per_100_reviews
FROM complaints AS c
JOIN period_totals AS t USING (app_name, period)
ORDER BY c.app_name, c.grp, c.period;

-- ------------------------------------------------------------
-- Kuda: reading list, Sep-Oct (prints review text)
-- ------------------------------------------------------------
WITH picked AS (
  SELECT r.review_id, r.primary_label
  FROM fintech_reviews.rule_labels_v3 AS r
  JOIN (
    SELECT review_id, review_month
    FROM fintech_reviews.clean_reviews
  ) AS m USING (review_id)
  WHERE r.app_name = 'Kuda'
    AND m.review_month >= DATE '2026-09-01'
    AND r.rating <= 2
    AND r.primary_label IN ('account_restriction', 'fraud_security', 'poor_support')
)
SELECT p.primary_label, c.review_date, c.review_text
FROM picked AS p
JOIN fintech_reviews.clean_reviews AS c USING (review_id)
ORDER BY c.review_date
LIMIT 60;

-- ------------------------------------------------------------
-- Kuda: monthly counts of restriction / support / fraud tags
-- ------------------------------------------------------------
SELECT
  m.review_month,
  COUNTIF(r.primary_label = 'account_restriction') AS account_restriction,
  COUNTIF(r.primary_label = 'poor_support') AS poor_support,
  COUNTIF(r.primary_label = 'fraud_security') AS fraud_security
FROM fintech_reviews.rule_labels_v3 AS r
JOIN (
  SELECT review_id, review_month
  FROM fintech_reviews.clean_reviews
) AS m USING (review_id)
WHERE r.app_name = 'Kuda'
  AND r.rating <= 2
GROUP BY m.review_month
ORDER BY m.review_month;

-- ------------------------------------------------------------
-- Reply rate and reply speed (all ratings)
-- ------------------------------------------------------------
SELECT
  app_name,
  COUNT(*) AS reviews,
  ROUND(COUNTIF(has_reply) / COUNT(*) * 100, 1) AS reply_rate_pct,
  ROUND(COUNTIF(has_reply AND rating <= 2) / COUNTIF(rating <= 2) * 100, 1) AS reply_rate_unhappy_pct,
  ROUND(COUNTIF(has_reply AND rating >= 4) / COUNTIF(rating >= 4) * 100, 1) AS reply_rate_happy_pct,
  APPROX_QUANTILES(reply_hours, 100)[OFFSET(50)] AS middle_hours_to_reply
FROM fintech_reviews.clean_reviews
GROUP BY app_name
ORDER BY reply_rate_pct DESC;

-- ------------------------------------------------------------
-- Versions: unhappy rate by app version
-- ------------------------------------------------------------
SELECT
  r.app_name,
  c.app_version,
  MIN(DATE(c.review_date)) AS first_seen,
  COUNT(*) AS reviews,
  COUNTIF(r.rating <= 2 AND r.primary_label != 'positive_text') AS unhappy,
  ROUND(COUNTIF(r.rating <= 2 AND r.primary_label != 'positive_text') / COUNT(*) * 100, 1) AS adjusted_rate_pct
FROM fintech_reviews.rule_labels_v3 AS r
JOIN (
  SELECT review_id, app_version, review_date
  FROM fintech_reviews.clean_reviews
) AS c USING (review_id)
WHERE c.app_version != 'unknown'
GROUP BY r.app_name, c.app_version
HAVING COUNT(*) >= 150
ORDER BY r.app_name, first_seen;

-- ------------------------------------------------------------
-- Moniepoint 1.75.0 / 1.76.0 reading list (prints review text)
-- ------------------------------------------------------------
WITH picked AS (
  SELECT r.review_id, r.primary_label, c.app_version
  FROM fintech_reviews.rule_labels_v3 AS r
  JOIN (
    SELECT review_id, app_version
    FROM fintech_reviews.clean_reviews
  ) AS c USING (review_id)
  WHERE r.app_name = 'Moniepoint'
    AND c.app_version IN ('1.75.0', '1.76.0')
    AND r.rating <= 2
    AND r.primary_label != 'positive_text'
)
SELECT p.app_version, p.primary_label, t.review_date, t.review_text
FROM picked AS p
JOIN fintech_reviews.clean_reviews AS t USING (review_id)
ORDER BY t.review_date
LIMIT 80;

-- ------------------------------------------------------------
-- Bad days: spike detector
-- ------------------------------------------------------------
WITH daily AS (
  SELECT
    r.app_name,
    DATE(c.review_date) AS review_day,
    COUNTIF(r.rating <= 2 AND r.primary_label != 'positive_text') AS unhappy
  FROM fintech_reviews.rule_labels_v3 AS r
  JOIN (
    SELECT review_id, review_date
    FROM fintech_reviews.clean_reviews
  ) AS c USING (review_id)
  GROUP BY r.app_name, review_day
),
scored AS (
  SELECT
    app_name,
    review_day,
    unhappy,
    AVG(unhappy) OVER (PARTITION BY app_name) AS avg_unhappy,
    STDDEV(unhappy) OVER (PARTITION BY app_name) AS sd_unhappy
  FROM daily
)
SELECT
  app_name,
  review_day,
  unhappy,
  ROUND(avg_unhappy, 1) AS usual_per_day,
  ROUND((unhappy - avg_unhappy) / sd_unhappy, 1) AS spike_score
FROM scored
WHERE (unhappy - avg_unhappy) / sd_unhappy >= 3
ORDER BY spike_score DESC;

-- ------------------------------------------------------------
-- Bad days: complaint types on the biggest spike days
-- ------------------------------------------------------------
SELECT
  r.app_name,
  c.review_day,
  r.primary_label,
  COUNT(*) AS reviews
FROM fintech_reviews.rule_labels_v3 AS r
JOIN (
  SELECT review_id, DATE(review_date) AS review_day
  FROM fintech_reviews.clean_reviews
  WHERE DATE(review_date) IN ('2026-06-24', '2025-12-02', '2025-12-03', '2025-11-25')
) AS c USING (review_id)
WHERE r.rating <= 2
  AND r.primary_label != 'positive_text'
  AND (
    (r.app_name = 'Kuda'    AND c.review_day = '2026-06-24') OR
    (r.app_name = 'Palmpay' AND c.review_day IN ('2025-12-02', '2025-12-03')) OR
    (r.app_name = 'Opay'    AND c.review_day = '2025-11-25')
  )
GROUP BY r.app_name, c.review_day, r.primary_label
ORDER BY r.app_name, c.review_day, reviews DESC;

-- ------------------------------------------------------------
-- Bad days: reading list (prints review text)
-- ------------------------------------------------------------
SELECT
  r.app_name,
  DATE(c.review_date) AS review_day,
  r.rating,
  c.review_text
FROM fintech_reviews.rule_labels_v3 AS r
JOIN (
  SELECT review_id, review_date, review_text
  FROM fintech_reviews.clean_reviews
  WHERE DATE(review_date) IN ('2026-06-24', '2025-12-03')
) AS c USING (review_id)
WHERE r.rating <= 2
  AND r.primary_label = 'other'
  AND (
    (r.app_name = 'Kuda'    AND DATE(c.review_date) = '2026-06-24') OR
    (r.app_name = 'Palmpay' AND DATE(c.review_date) = '2025-12-03')
  )
ORDER BY r.app_name, c.review_date;
