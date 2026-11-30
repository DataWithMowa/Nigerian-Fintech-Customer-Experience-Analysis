-- Step 7: Complaint rules, version 3 (FINAL, frozen)
-- Used for every analysis and chart. Priority-ordered rules: positive_text, feature_request, app_access, ads, fraud, deductions, loans, failed_transaction, missing_money, account_restriction, verification, charges, card, support, general, other.
-- Project: Nigerian Fintech Customer Experience Analysis (BigQuery dataset: fintech_reviews)

-- ------------------------------------------------------------
-- Create rule_labels_v3
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE fintech_reviews.rule_labels_v3 AS
WITH base AS (
  SELECT review_id, app_name, rating, LOWER(review_text) AS txt
  FROM fintech_reviews.clean_reviews
  WHERE is_long_enough AND NOT has_non_latin_script
),
flags AS (
  SELECT
    review_id, app_name, rating,
    REGEXP_CONTAINS(txt, r"\b(love|loved|great|amazing|awesome|best|excellent|reliable|nice|good|thank|thanks|sweet|smart|enjoy|perfect|wonderful|okay|ok|fine|satisfied|happy|pleased|helpful|easy|easily|clear|smooth|fast\w*|quick\w*)\b") AS f_positive,
    REGEXP_CONTAINS(txt, r"\bnot\b|\bno\b|never|\bbut\b|problem|issue|fail|pending|declin|delay|slow|wrong|error|stole|scam|fraud|fake|worst|\bbad\b|poor|terrible|hate|useless|annoying|frustrat|\bplease\b|\bpls\b|\bfix\b|\bwhy\b|\bcan.?t\b|\bcannot\b|(don|won|didn|doesn|isn|wasn|couldn|haven|hasn|wouldn).?t\b|unable|disappoint|rubbish|nonsense|waste|\bstop\b|\bshould\b|\bhope\b") AS f_problem,
    REGEXP_CONTAINS(txt, r"should (add|put|allow|make|include|have)|(please|pls) (add|put|include|allow)|add (a|an|the|other|more|another)|put the|option (of|to|for)|allow (the )?option|switch account|delete (my )?account|deleting (my )?account|clos(e|ing) (my |the |said )?account|other means|(don.t|doesn.t|does not|do not) have (an? |the |any )?(option|loan|feature|service|entering|way)|isn.t any ?way|no way to|work on (another|other|more)") AS f_feature_request,
    REGEXP_CONTAINS(txt, r"login|log in|log(ged|ging)? me out|logout|can.t log|cannot log|sign in|otp|(sent|send|receive|got) (a|the|any) (verification )?code|crash|can.t open|cannot open|won.t open|not opening|opening the app|download|install|upgrad|up grad|(failed|unable|can.t|cannot) (to )?update") AS f_app_access_strong,
    REGEXP_CONTAINS(txt, r"\bads?\b|\bad.s\b|pop.?up|notification|\balerts?\b|coupon|advert|calling me|call me") AS f_ads_notifications,
    REGEXP_CONTAINS(txt, r"fraud\b|fraudulent|hack|fake|unauthori|changed my password|phish") AS f_fraud_strong,
    REGEXP_CONTAINS(txt, r"deducting|deductions|subscri|insurance|auto.?debit|auto.?renew|debited twice|deducted twice|charged twice|double (debit|deduct|charge)") AS f_unwanted_deductions,
    REGEXP_CONTAINS(txt, r"\bloan|borrow|repay|overdue|credit score|credit limit|due date|pay back|payback|disburs|interest rate|high interest|(an|your|the|their) interest|interest (is|of)") AS f_loan_issues,
    REGEXP_CONTAINS(txt, r"fail|pending|declin|not going through|won.t go|unsuccessful|time.?out|timed out|network|not confirmed") AS f_failed_strict,
    REGEXP_CONTAINS(txt, r"reversal|reverse|refund|deducted|debited|money back|withdraw|not received|didn.t receive|never received|hasn.t been received|haven.t received|yet to receive|can.t get my money|took my|taken my|stole my|steal my|scam my|waiting for (feedback|my money)|receiving my money|shorting|short of|don.t match|not match|missing|disappear|vanish") AS f_missing_money,
    REGEXP_CONTAINS(txt, r"frozen|freez|restrict|block|suspend|locked|unlock|post no debit|\bpnd\b|\blien\b|deactivat") AS f_account_restriction,
    REGEXP_CONTAINS(txt, r"scam|stole|stolen|thief|thieves|cheat|extort|fraudster") AS f_fraud_weak,
    REGEXP_CONTAINS(txt, r"\bnin\b|\bbvn\b|verif|\bface\b|selfie|\bkyc\b|camera") AS f_verification_kyc,
    REGEXP_CONTAINS(txt, r"transfer|transaction|\btop.?up\b|airtime|ussd|payment") AS f_failed_generic,
    REGEXP_CONTAINS(txt, r"update|not working|doesn.t work|not (even )?function|stuck|desktop|hard time|not showing|not loading|won.t load|keeps loading") AS f_app_access_weak,
    REGEXP_CONTAINS(txt, r"charge|\bfees?\b|stamp duty|too high|expensive") AS f_charges,
    REGEXP_CONTAINS(txt, r"\bcard|\batm\b|\bpos\b") AS f_card,
    REGEXP_CONTAINS(txt, r"customer (care|service|support)|\bsupport\b|respons|respond|no reply|nobody repl|chatbot|\bagent|resolve|email address") AS f_poor_support,
    REGEXP_CONTAINS(txt, r"useless|rubbish|worst|horrible|terrible|stupid|disappoint|hate|\bbad\b|\bpoor\b|not good|trouble|regret|nonsense|annoying|frustrat|waste|trustworthy|can.t trust|don.t trust|not (even )?easy|difficult|complicated|confusing|not giving me") AS f_general_dissatisfaction
  FROM base
)
SELECT
  *,
  CASE
    WHEN f_positive AND NOT f_problem THEN 'positive_text'
    WHEN f_feature_request THEN 'feature_request'
    WHEN f_app_access_strong THEN 'app_access'
    WHEN f_ads_notifications THEN 'ads_notifications'
    WHEN f_fraud_strong THEN 'fraud_security'
    WHEN f_unwanted_deductions THEN 'unwanted_deductions'
    WHEN f_loan_issues THEN 'loan_issues'
    WHEN f_failed_strict THEN 'failed_transaction'
    WHEN f_missing_money THEN 'missing_money'
    WHEN f_account_restriction THEN 'account_restriction'
    WHEN f_fraud_weak THEN 'fraud_security'
    WHEN f_verification_kyc THEN 'verification_kyc'
    WHEN f_failed_generic THEN 'failed_transaction'
    WHEN f_app_access_weak THEN 'app_access'
    WHEN f_charges THEN 'charges'
    WHEN f_card THEN 'card_issues'
    WHEN f_poor_support THEN 'poor_support'
    WHEN f_general_dissatisfaction THEN 'general_dissatisfaction'
    WHEN f_positive THEN 'positive_text'
    ELSE 'other'
  END AS primary_label
FROM flags;
