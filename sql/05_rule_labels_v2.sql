-- Step 5: Complaint rules, version 2
-- Second rule set, built after reading reviews the v1 rules missed. Output of block 1 prints review text: do not publish it.
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- Reading list: unhappy reviews tagged "other" (to find what the rules miss)
-- ------------------------------------------------------------
WITH other_unhappy AS (
  SELECT l.review_id
  FROM fintech_reviews.rule_labels AS l
  JOIN fintech_reviews.reply_types AS r USING (review_id)
  WHERE l.primary_label = 'other'
    AND l.rating <= 2
    AND r.reply_type != 'rating_mismatch'
)
SELECT c.review_id, c.app_name, c.rating, c.review_text
FROM fintech_reviews.clean_reviews AS c
JOIN other_unhappy AS o USING (review_id)
ORDER BY FARM_FINGERPRINT(c.review_id)
LIMIT 60;

-- ------------------------------------------------------------
-- Create rule_labels_v2
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE fintech_reviews.rule_labels_v2 AS
WITH base AS (
  SELECT review_id, app_name, rating, LOWER(review_text) AS txt
  FROM fintech_reviews.clean_reviews
  WHERE is_long_enough AND NOT has_non_latin_script
),
flags AS (
  SELECT
    review_id, app_name, rating,
    REGEXP_CONTAINS(txt, r"fraud|scam|hack|stole|stolen|thief|thieves|extort|untrustworthy|not trustworthy|can.t trust|don.t trust|defam") AS f_fraud_security,
    REGEXP_CONTAINS(txt, r"frozen|freez|restrict|block|suspend|locked|unlock|post no debit|\bpnd\b|\blien\b|deactivat") AS f_account_restriction,
    REGEXP_CONTAINS(txt, r"deducting|deductions|subscri|insurance|flexi|auto.?debit|auto.?renew") AS f_unwanted_deductions,
    REGEXP_CONTAINS(txt, r"\bloan|borrow|interest|repay|overdue|credit score|credit limit|due date|pay back|payback|disburs") AS f_loan_issues,
    REGEXP_CONTAINS(txt, r"reversal|reverse|refund|deducted|debited|money back|withdraw|not received|didn.t receive|never received|hasn.t been received|haven.t received|yet to receive|can.t get my money") AS f_missing_money,
    REGEXP_CONTAINS(txt, r"fail|pending|declin|not going through|won.t go|unsuccessful|transfer|transaction|top up|topup|airtime|ussd") AS f_failed_transaction,
    REGEXP_CONTAINS(txt, r"\bnin\b|\bbvn\b|verif|\bface\b|selfie|\bkyc\b|camera") AS f_verification_kyc,
    REGEXP_CONTAINS(txt, r"login|log in|sign in|log(ged|ging)? me out|logout|can.t open|cannot open|won.t open|not opening|opening the app|crash|network|otp|update|upgrade|up grad|download|install|not (even )?working|not function|doesn.t work|stuck|desktop") AS f_app_access,
    REGEXP_CONTAINS(txt, r"\bads?\b|\bad.s\b|pop.?up|notification|coupon|advert|calling me|call me") AS f_ads_notifications,
    REGEXP_CONTAINS(txt, r"charge|\bfees?\b|stamp duty|too high|expensive") AS f_charges,
    REGEXP_CONTAINS(txt, r"\bcard|\batm\b|\bpos\b") AS f_card,
    REGEXP_CONTAINS(txt, r"customer (care|service|support)|\bsupport\b|respons|respond|no reply|nobody repl|chatbot|\bagent") AS f_poor_support,
    REGEXP_CONTAINS(txt, r"should add|please add|add other|add more|option (of|to)|allow (the )?option|delete (my )?account|deleting account|other means") AS f_feature_request,
    REGEXP_CONTAINS(txt, r"useless|rubbish|worst|horrible|terrible|stupid|disappoint|hate|\bbad\b|\bpoor\b|not good|trouble|regret|nonsense|annoying|frustrat|waste") AS f_general_dissatisfaction,
    REGEXP_CONTAINS(txt, r"\b(love|loved|great|amazing|awesome|best|excellent|fast|reliable|nice|good|thank|thanks|sweet|smart|enjoy|perfect|wonderful)\b") AS f_positive_text
  FROM base
)
SELECT
  *,
  CASE
    WHEN f_fraud_security THEN 'fraud_security'
    WHEN f_account_restriction THEN 'account_restriction'
    WHEN f_unwanted_deductions THEN 'unwanted_deductions'
    WHEN f_loan_issues THEN 'loan_issues'
    WHEN f_missing_money THEN 'missing_money'
    WHEN f_failed_transaction THEN 'failed_transaction'
    WHEN f_verification_kyc THEN 'verification_kyc'
    WHEN f_app_access THEN 'app_access'
    WHEN f_ads_notifications THEN 'ads_notifications'
    WHEN f_charges THEN 'charges'
    WHEN f_card THEN 'card_issues'
    WHEN f_poor_support THEN 'poor_support'
    WHEN f_feature_request THEN 'feature_request'
    WHEN f_general_dissatisfaction THEN 'general_dissatisfaction'
    WHEN f_positive_text THEN 'positive_text'
    ELSE 'other'
  END AS primary_label
FROM flags;

-- ------------------------------------------------------------
-- Tag counts (v2)
-- ------------------------------------------------------------
SELECT
  primary_label,
  COUNT(*) AS reviews,
  COUNTIF(rating <= 2) AS unhappy_reviews
FROM fintech_reviews.rule_labels_v2
GROUP BY primary_label
ORDER BY unhappy_reviews DESC;
