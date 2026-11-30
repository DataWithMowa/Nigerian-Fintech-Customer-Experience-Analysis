-- Step 3: Complaint rules, version 1
-- First rule set. Superseded by v3, kept to show how the rules improved.
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- Create rule_labels (v1)
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE fintech_reviews.rule_labels AS
WITH base AS (
  SELECT review_id, app_name, rating, LOWER(review_text) AS txt
  FROM fintech_reviews.clean_reviews
  WHERE is_long_enough AND NOT has_non_latin_script
),
flags AS (
  SELECT
    review_id, app_name, rating,
    REGEXP_CONTAINS(txt, r"fraud|scam|hack|stolen|thief|thieves") AS f_fraud_security,
    REGEXP_CONTAINS(txt, r"frozen|freez|restrict|blocked|suspend|locked|post no debit|\bpnd\b|\blien\b|deactivat") AS f_account_restriction,
    REGEXP_CONTAINS(txt, r"\bloan|borrow|interest|repay|overdue") AS f_loan_issues,
    REGEXP_CONTAINS(txt, r"reversal|reverse|refund|deducted|debited|money back|not received|didn.t receive|never received") AS f_missing_money,
    REGEXP_CONTAINS(txt, r"fail|pending|declin|not going through|won.t go|unsuccessful|transfer|transaction") AS f_failed_transaction,
    REGEXP_CONTAINS(txt, r"login|log in|sign in|can.t open|cannot open|won.t open|not opening|crash|network|otp|update|not working|stuck") AS f_app_access,
    REGEXP_CONTAINS(txt, r"charge|\bfees?\b|stamp duty|too high|expensive") AS f_charges,
    REGEXP_CONTAINS(txt, r"\bcard|\batm\b|\bpos\b") AS f_card,
    REGEXP_CONTAINS(txt, r"customer (care|service|support)|\bsupport\b|no response|no reply|not respond|chatbot|\bagent") AS f_poor_support
  FROM base
)
SELECT
  *,
  CASE
    WHEN f_fraud_security THEN 'fraud_security'
    WHEN f_account_restriction THEN 'account_restriction'
    WHEN f_loan_issues THEN 'loan_issues'
    WHEN f_missing_money THEN 'missing_money'
    WHEN f_failed_transaction THEN 'failed_transaction'
    WHEN f_app_access THEN 'app_access'
    WHEN f_charges THEN 'charges'
    WHEN f_card THEN 'card_issues'
    WHEN f_poor_support THEN 'poor_support'
    ELSE 'other'
  END AS primary_label
FROM flags;

-- ------------------------------------------------------------
-- Tag counts (v1)
-- ------------------------------------------------------------
SELECT
  primary_label,
  COUNT(*) AS reviews,
  COUNTIF(rating <= 2) AS unhappy_reviews
FROM fintech_reviews.rule_labels
GROUP BY primary_label
ORDER BY unhappy_reviews DESC;
