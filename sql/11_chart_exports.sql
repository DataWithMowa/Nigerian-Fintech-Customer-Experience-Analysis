-- Step 11: Summary tables for the dashboard
-- Each result was saved to Google Sheets and charted in Looker Studio. No review text in any of these.
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- chart1_unhappy_rate_by_app
-- ------------------------------------------------------------
SELECT
  app_name,
  COUNT(*) AS reviews,
  COUNTIF(rating <= 2) AS low_star_reviews,
  COUNTIF(rating <= 2 AND primary_label != 'positive_text') AS unhappy_adjusted,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(rating <= 2 AND primary_label != 'positive_text'),
    COUNT(*)), 1) AS unhappy_rate_pct
FROM fintech_reviews.rule_labels_v3
GROUP BY app_name
ORDER BY unhappy_rate_pct DESC;

-- ------------------------------------------------------------
-- chart2_complaint_groups_by_app
-- ------------------------------------------------------------
WITH grp_map AS (
  SELECT 'failed_transaction' AS primary_label, 'money_and_transfers' AS grp UNION ALL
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
  SELECT 'general_dissatisfaction', 'no_specific_problem'
),
app_totals AS (
  SELECT app_name, COUNT(*) AS total_reviews
  FROM fintech_reviews.rule_labels_v3
  GROUP BY app_name
),
unhappy AS (
  SELECT app_name, primary_label
  FROM fintech_reviews.rule_labels_v3
  WHERE rating <= 2
    AND primary_label != 'positive_text'
)
SELECT
  u.app_name,
  COALESCE(m.grp, 'other') AS complaint_group,
  COUNT(*) AS complaints,
  ROUND(100 * COUNT(*) / t.total_reviews, 2) AS per_100_reviews
FROM unhappy AS u
LEFT JOIN grp_map AS m USING (primary_label)
JOIN app_totals AS t USING (app_name)
GROUP BY u.app_name, complaint_group, t.total_reviews
ORDER BY u.app_name, per_100_reviews DESC;

-- ------------------------------------------------------------
-- chart3_unhappy_rate_by_month
-- ------------------------------------------------------------
WITH monthly AS (
  SELECT
    r.app_name,
    c.review_month,
    COUNT(*) AS reviews,
    COUNTIF(r.rating <= 2 AND r.primary_label != 'positive_text') AS unhappy
  FROM fintech_reviews.rule_labels_v3 AS r
  JOIN (
    SELECT review_id, review_month
    FROM fintech_reviews.clean_reviews
  ) AS c USING (review_id)
  GROUP BY r.app_name, c.review_month
)
SELECT
  app_name,
  review_month,
  reviews,
  unhappy,
  ROUND(100 * SAFE_DIVIDE(unhappy, reviews), 1) AS unhappy_rate_pct
FROM monthly
ORDER BY app_name, review_month;

-- ------------------------------------------------------------
-- chart4_bad_days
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
  unhappy AS unhappy_reviews,
  ROUND(avg_unhappy, 1) AS usual_per_day,
  ROUND((unhappy - avg_unhappy) / sd_unhappy, 1) AS spike_score
FROM scored
WHERE (unhappy - avg_unhappy) / sd_unhappy >= 3
ORDER BY spike_score DESC;

-- ------------------------------------------------------------
-- chart5_support_replies
-- ------------------------------------------------------------
SELECT
  app_name,
  COUNT(*) AS low_star_reviews,
  COUNTIF(has_reply) AS replied,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(has_reply), COUNT(*)), 1) AS reply_rate_pct,
  ROUND(APPROX_QUANTILES(reply_hours, 100)[OFFSET(50)], 1) AS median_reply_hours,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(reply_hours <= 24), COUNTIF(has_reply)), 1) AS replied_within_24h_pct
FROM fintech_reviews.clean_reviews
WHERE rating <= 2
GROUP BY app_name
ORDER BY reply_rate_pct DESC;
