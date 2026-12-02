# How to rebuild this project (full method)

- This file explains every step, definition and table, so anyone can repeat the analysis.
- For the results and recommendations, see the [README](README.md).

## 1. Overview

| Item | Value |
|---|---|
| Question | What do Nigerian users complain about most in money apps, and how do the apps compare? |
| Apps | Opay, Palmpay, Moniepoint, Kuda, FairMoney |
| Source | Public Google Play reviews, country `ng`, language `en` |
| Window | 1 Nov 2025 to 31 Oct 2026 (the same for every app) |
| Raw reviews | 159,428 |
| Reviews analysed | 77,099 (at least 20 characters, Latin script) |
| Warehouse | Google BigQuery (Sandbox, no billing), dataset `fintech_reviews` |
| Charts | Google Sheets exports shown in Looker Studio |

## 2. Rebuild steps

1. **Collect.** Run `colab/01_collect_reviews.py` in Google Colab (`!pip install google-play-scraper` first). It writes `raw_reviews.csv`. The window is set by dates, not by a review cap, so every app covers the same period. Keep this file private (see Privacy).
2. **Load.** In BigQuery, create the dataset `fintech_reviews` and load the CSV as `raw_reviews`. Use auto-detect and allow quoted newlines.
3. **Run the SQL files in number order** (`sql/01` to `sql/11`). Notes:
   - `06_hand_check_setup.sql` creates `hand_sample` (200 reviews in a fixed order). You label them yourself and upload the labels as `hand_labels (n, review_id, my_label)`. The labels must come from you, not from the rules.
   - `07_rule_labels_v3.sql` is the final rule set. It is frozen and used for every chart.
   - `10_model.sql` trains the BigQuery ML models. Run the statements one at a time.
4. **Export the five summary tables** in `11_chart_exports.sql` to Google Sheets (Save results, Google Sheets) or CSV.
5. **Build the dashboard** from those Sheets (section 8).

## 3. Tables created

| Table | Made by | What it holds |
|---|---|---|
| `raw_reviews` | CSV load | Reviews exactly as collected |
| `clean_reviews` | `02` | Trimmed text, helper columns (see section 4) |
| `rule_labels`, `rule_labels_v2`, `rule_labels_v3` | `03`, `05`, `07` | Complaint flags and one `primary_label` per review |
| `reply_types` | `04` | Kind of developer reply (no reply, rating mismatch, apology, other) |
| `hand_sample`, `hand_labels` | `06` | 200 reviews and the hand labels |
| `model_data` | `10` | Model inputs: cleaned text, answer, train/test split |
| `unhappy_model_a`, `unhappy_model_b` | `10` | BigQuery ML models |

Sandbox tables and models expire after about 60 days. The SQL is the source of truth: re-run it to rebuild.

## 4. Definitions

- **Unhappy review:** A review with a rating of 1 or 2 stars.
- **Adjusted unhappy review:** A 1- or 2-star review whose text is not clearly positive. This removes reviews where the written feedback is positive but the star rating is low.
- **Unhappy rate:** The percentage of adjusted unhappy reviews out of all analysed reviews for an app. This makes it easier to compare apps of different sizes.
- **Complaints per 100 reviews:** The number of complaints in a group for every 100 reviews analysed. The complaint groups add up to the app's unhappy rate.
- **Spike day:** A day when an app received an unusually high number of unhappy reviews — at least 3 standard deviations above its average daily number. There were 16 such days.
- **Reply time:** The number of hours between a review and the developer's reply. Only replies made on or after the review date were included. A middle (median) reply time of 0 means the reply came in less than one hour.
- **Wrong-star review:** A review with 1 or 2 stars but clearly positive written feedback. These were labelled `positive_text` and made up about 12% of all low-star reviews.

### Key columns in `clean_reviews`

`review_id`, `app_name`, `review_text` (trimmed), `rating`, `review_date`, `review_month`, `thumbs_up_count`, `app_version` (`unknown` when missing), `developer_reply`, `reply_date`, `text_length`, `word_count`, `is_long_enough` (20+ characters), `has_non_latin_script`, `is_unhappy`, `has_reply`, `reply_hours`.

## 5. Complaint tagging

Each review is checked for keywords using set rules (regular expressions). It may match more than one category, but only one main label (`primary_label`) is assigned based on a fixed priority order. The first matching category is selected.

`positive_text` (positive wording and no problem wording), `feature_request`, `app_access`, `ads_notifications`, `fraud_security` (strong words), `unwanted_deductions`, `loan_issues`, `failed_transaction` (strict), `missing_money`, `account_restriction`, `fraud_security` (weak words), `verification_kyc`, `failed_transaction` (generic), `app_access` (weak words), `charges`, `card_issues`, `poor_support`, `general_dissatisfaction`, `positive_text` (fallback), `other`.

**Broad groups** used in the dashboard:

| Group | Tags |
|---|---|
| Money and transfers | failed_transaction, missing_money, unwanted_deductions, charges, card_issues |
| Loans | loan_issues |
| App and access | app_access, verification_kyc, ads_notifications |
| Account, support and trust | account_restriction, fraud_security, poor_support |
| Feature request | feature_request |
| No specific problem | general_dissatisfaction |
| Other | other |

### Hand-Check Protocol

1. I selected 200 reviews with ratings of 3 stars or less. I used `FARM_FINGERPRINT` to keep the sample in the same order every time the process runs.
2. I read and labelled the reviews manually without looking at the labels assigned by the keyword rules.
3. I divided the reviews into two groups:
   - Reviews 1–100 were used to improve the labelling rules.
   - Reviews 101–200 were kept separate and used only to test the final rules.
4. **Results:** Version 3 correctly labelled 90% of the first group but only 61% of the final test group (69% when using broader categories).

The difference suggests that the rules became too closely fitted to the first group and did not perform as well on new reviews. This is called **overfitting**.

I stopped making further adjustments and used the final test results to report performance.

## 6. The model

- **Target:** `unhappy` = 1 for 1-2 stars, 0 for 4-5 stars. 3-star reviews are excluded because they are mixed.
- **Features:** single words and word pairs from lowercased text, with app names and punctuation removed (so the model can't learn an app name as a signal).
- **Split:** 80% train and 20% test, by `ABS(MOD(FARM_FINGERPRINT(review_id), 10)) < 8`. Train 58,912, test 14,762. The split is the same on every run.
- **Type:** `LOGISTIC_REG` with `auto_class_weights = TRUE`, because only about 16% of reviews are unhappy.
- **Model A** trains on all reviews. **Model B** trains without suspected wrong-star reviews. B is the final model.
- **Scoring:** precision, recall, F1, accuracy and ROC AUC on the test reviews. Always guessing "happy" scores about 84% accuracy and catches no unhappy review, so accuracy alone is not used.
- **Warning words:** the model's own weight list was dominated by rare word pairs and was not used. Warning words come from a plain SQL count of how often each word appears in unhappy reviews, for words used in at least 100 reviews.

| Test set | Model | Precision | Recall | F1 | ROC AUC |
|---|---|---|---|---|---|
| Full test (14,762) | A | 0.719 | 0.636 | 0.675 | 0.867 |
| Full test (14,762) | **B** | **0.741** | **0.667** | **0.702** | **0.883** |
| Test without wrong-star reviews | A | 0.717 | 0.720 | 0.719 | 0.913 |
| Test without wrong-star reviews | B | 0.740 | 0.760 | 0.750 | 0.936 |

## 7. Dashboard data (Sheets used)

| Sheet | Query | Used for |
|---|---|---|
| `chart1_unhappy_rate_by_app` | `11_chart_exports.sql`, query 1 | Bar chart: unhappy rate by app |
| `chart2_complaint_groups_by_app` | query 2 | Heat map table: complaints per 100 reviews |
| `chart3_unhappy_rate_by_month` | query 3 | Line chart: monthly unhappy rate |
| `chart4_bad_days` | query 4 | Table: spike days |
| `chart5_support_replies` | query 5 | Table: reply rate and speed |

None of these contain review text or developer replies.

## 8. Rebuilding the charts in Looker Studio

1. Add each Sheet as a data source (Google Sheets connector).
2. Chart 1: bar chart, dimension `app_name`, metric `unhappy_rate_pct`, sorted high to low.
3. Chart 2: pivot table with heat map, rows `app_name`, columns a cleaned `complaint_group` (`REGEXP_REPLACE(complaint_group, "_", " ")`), metric `per_100_reviews` (sum).
4. Chart 3: time series (line), dimension `review_month` set to **Year Month** (not month of year, which mixes Nov 2025 with Nov 2026), breakdown `app_name`, metric `unhappy_rate_pct`.
5. Chart 4: table sorted by `spike_score`, descending.
6. Chart 5: table sorted by median reply hours, ascending.

## 9. BigQuery Sandbox rules followed

No `SELECT *` on tables, only the needed columns, early filters, aggregation before joins, no random or current-time functions (so results cache and repeat), and review text is read only when reading is the point. The project stayed inside the free 1 TiB monthly quota.

## 10. Privacy

- Only public reviews were used.
- Developer replies contain user names, so `raw_reviews.csv` is excluded from the repository (`.gitignore`).
- No review text and no replies are published in the data folder or the dashboard.
- Several SQL files print review text for reading. Their output is for analysis only.

## 11. Known limits

- See the README section "Limits".
- In short: only reviewers, only English 20+ character Latin-script reviews on Google Play, tags about 61% right (69% by group), outages inferred from reviews and not confirmed, and no cause claimed.
