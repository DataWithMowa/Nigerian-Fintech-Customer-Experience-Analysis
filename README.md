<p align="center">
<img width="2560" height="1057" alt="github banner edited" src="https://github.com/user-attachments/assets/71a65aa6-f3fd-41c9-a14e-46748cef4ac3" />
</p>

# Nigerian Fintech Customer Experience Analysis

**What do Nigerian users complain about most in money apps, and how do the apps compare?**

I wanted to find out, so I collected 159,428 Google Play reviews of Opay, Palmpay, Moniepoint, Kuda and FairMoney (Nov 2025 to Oct 2026). After cleaning, I analysed 77,099 of them in BigQuery SQL. I kept English reviews of at least 20 characters, because very short reviews like "good" or "nice" say nothing about what went wrong.

An end-to-end SQL project on collected **159,428 Google Play reviews** of five Nigerian money apps (Opay, Palmpay, Moniepoint, Kuda, FairMoney), covering 1 Nov 2025 to 31 Oct 2026. After cleaning, I analysed **77,099** of them. Built in **BigQuery SQL** (including **BigQuery ML**), with a **Looker Studio** dashboard.

- [**Open the live dashboard**](https://datastudio.google.com/reporting/064d13dc-5193-4bba-a11f-b23e9107cd24) 
- [Full rebuild guide](HOW_TO_REBUILD.md) 
- [SQL files](sql/)

## A note before the numbers

Reviews are not a perfect mirror of what users feel. Some people post for rewards, some post to push an app's rating, and some simply tap the wrong star. I can't tell which reviews are paid, so I did not assume any are. I checked the data instead:

* About **12% of low-star reviews have clearly positive text** (for example "very good app" with 1 star). They exist in all five apps, and I removed them from the "unhappy" count so they don't distort it.
* The ranking of the apps stays the same with or without that fix.
* Every conclusion below is about **the reviews collected**, not about all users of an app.

## Findings at a glance (for a quick read)

1. **Palmpay has the highest share of unhappy reviews (24.4%). Opay has the lowest (7.3%).** Palmpay's rate is more than 3 times Opay's, even though Opay has the most reviews (32,695). Palmpay's *best* month (18.2%) was still worse than Opay's *worst* month (10.7%).
2. **The two biggest complaints are the same across most apps: getting into the app, and money and transfers going wrong** (failed or stuck transfers, deductions). FairMoney is the exception: about half its complaints are about loans.
3. **Complaints arrive in bursts, and the bursts look like outages.** 16 days had unhappy reviews far above normal. The biggest: Kuda on 24 Jun 2026 (54 unhappy reviews, about 12 times a normal day) and Palmpay on 2 to 3 Dec 2025 (116 over two days, with users describing the app not working for up to 24 hours). The companies have not confirmed these.
4. **One Palmpay product drives a lot of anger: insurance.** 218 Palmpay reviews mention it and 80% are unhappy. Across the other four apps, only 7 reviews mention it. Users say about ₦1,000 was taken monthly for a health plan they did not knowingly sign up for.
5. **Fast replies are not the same as fewer complaints.** Kuda and FairMoney reply within the hour for most low-star reviews, yet both still have high complaint rates. Palmpay (about 20 hours) and Moniepoint (about 16 hours) are the slowest.
6. **A simple word model can flag unhappy reviews with about 74% precision and 67% recall** (tested on reviews it had never seen). It is a working first model, not a perfect one.

## Dashboard Overview

![Dashboard preview](https://github.com/user-attachments/assets/29d5f9af-f154-4f1c-bd0d-c5916c8a6dda)

- [**Open the live dashboard**](https://datastudio.google.com/reporting/064d13dc-5193-4bba-a11f-b23e9107cd24) 

*Three pages: overview (unhappy rate and complaint types), over time (monthly trend and bad days), and support (reply speed).*

## The three business questions

### 1. What do users complain about most?

Complaints per 100 reviews written, by broad group (an app's row adds up to its unhappy rate):

|App|Money and transfers|App and access|Account, support and trust|Loans|Unhappy rate|
|-|-|-|-|-|-|
|Palmpay|**6.51**|4.01|**3.43**|4.35|24.4%|
|FairMoney|1.79|3.05|1.15|**9.19**|18.3%|
|Kuda|4.18|**5.28**|2.28|0.40|16.4%|
|Moniepoint|3.72|**5.20**|0.57|0.42|12.9%|
|Opay|1.85|2.12|0.60|0.76|7.3%|

The strongest warning words (words that appear mostly in unhappy reviews, when the normal unhappy share is about 14%) fall in four groups:

* **Anger:** worst (95% of reviews with this word are unhappy), useless (93%), terrible (89%)
* **Money:** refund (78%), debited (76%), deducted (76%)
* **Waiting:** weeks (79%), hours (76%), days (69%)
* **Chasing support:** telling (80%), calling (77%), told (74%)

In short, a failed or stuck transfer annoys people, and chasing support without an answer makes them angrier.

### 2. Are complaints increasing?

Not across the board. It depends on the app.

* **Opay** stayed low all year (5% to 11%). **Palmpay** stayed high (18% to 28%). **FairMoney** stayed in the middle (16% to 22%).
* **Kuda rose:** from about 11% to 12% in early 2026 to 23% to 25% in September and October. October is a thin month (468 reviews), so I treat September as the more reliable sign.
* **Moniepoint spiked in October (20.9%)**, but a single morning (4 Oct) accounts for 26 of that month's 119 unhappy reviews.
* Monthly spikes are often a few bad days, not a slow drift.

### 3. Are competitors experiencing the same problems?

Partly. Access and money problems are common to every app. But each app has its own pattern:

* **Palmpay:** high in nearly every group, plus the insurance deductions.
* **Kuda:** trust and support complaints about 4 times Moniepoint's and Opay's.
* **FairMoney:** loans dominate.
* **Moniepoint:** mostly access and money, with few support or loan complaints.
* **Opay:** lowest in almost every group.

## Support replies

Share of 1-2 star reviews that got a reply, and how fast:

|App|Replied to|Middle reply time|Replied within 24 hours|
|-|-|-|-|
|Kuda|99.2%|under 1 hour|89.7%|
|FairMoney|98.4%|under 1 hour|93.8%|
|Opay|97.0%|2 hours|93.4%|
|Moniepoint|91.4%|16 hours|62.6%|
|Palmpay|100%|20 hours|55.1%|

This measures whether a reply was sent and how fast, not whether it helped. Replies under an hour are probably automatic, but that is not confirmed.

## Recommendations

|For|Suggestion|Evidence|
|-|-|-|
|Palmpay|Make insurance sign-up an explicit step, let users cancel in one tap, and send a message when money is taken|218 reviews, 80% unhappy, almost none elsewhere|
|All apps|Show an in-app status message during outages, and send a follow-up when service is back|Reviews on spike days say "no word from the company"|
|Kuda|Look at account restrictions and support handling|Trust and support complaints about 4 times its peers|
|FairMoney|Split loan complaints into types (interest, limits, repayment, collections) to find what to fix|Loans are about half of all its complaints|
|Moniepoint|Reply to every low-star review and cut reply time|8.6% unanswered, 16-hour middle reply|

These are suggestions drawn from review patterns. They are not estimates of how many complaints a fix would remove.

## Why this project is useful in the real world (Real-World Value & Impact)

These are things the project shows or could be extended to do. I've marked what was actually proved and what is an extension.

### 1. Spotting outages from the users' side *(shown by the spike analysis)*
* Reviews jump on days when the app stops working. A company could watch unhappy reviews per hour as an extra warning signal.
* It would not replace the company's own monitoring. It is a backup that tells you how users feel, and reviews arrive with some delay.

### 2. Knowing what to fix first *(shown)*
* It ranks complaint types: getting into the app and money or transfer problems come first for most apps.
* It shows where each app is different, so each team knows its own priority (loans for FairMoney, trust and support for Kuda, insurance for Palmpay).

### 3. Catching product and billing problems *(shown by the Palmpay insurance finding)*
* 218 reviews, 80% unhappy, almost none elsewhere. This is the kind of signal a product or compliance team would want to see early, before it grows into a trust problem.

### 4. Comparing with competitors *(shown)*
* Each app can see how it does against the others using rates, not counts. A big app with lots of reviews isn't automatically worse, and Opay shows this.

### 5. Improving customer support *(shown by the reply analysis)*
* It shows how fast each app replies and how many unhappy reviews go unanswered (Moniepoint skipped about 1 in 11).
* It also shows that fast replies alone did not reduce complaints, so quality matters, not just speed.

### 6. Checking releases *(partly shown by the app-version analysis)*
* A team can see whether complaints rise after a new version, and whether a bad day is behind a rise or the update itself (as with Moniepoint on 4 October).

### 7. Sorting reviews automatically *(shown by the model, a first version)*
* The model catches about 2 in 3 unhappy reviews and is right about 3 times in 4. A team could use it to push the most unhappy reviews to the top of the reply queue.
* It's a first version. It still misses a third of them.

### 8. Cleaning up ratings *(shown by the wrong-star check)*
* About 12% of low-star reviews have clearly positive text. Finding them gives a truer picture of how users feel than the star average alone.

### 9. Wider uses *(extensions, not shown yet)*
* Investors and analysts could use review trends as a light early sign of customer trust.
* The same method works for any app, bank or country, and could be repeated each month.

---

> **Note:** Reviews are a backup signal, not a replacement for a company's own monitoring, and they cover only people who chose to write. 
> 
> **Next step:** Compare the spike days with confirmed downtimes (official status posts and news) and then count unhappy reviews per hour.

This analysis shows that app reviews can tell a company what to fix first, where it falls behind its competitors, and when something is breaking, without needing access to the company's own data.


## How the analysis was done

```
Google Play reviews  ->  BigQuery (raw)  ->  clean table  ->  complaint rules (v1, v2, v3)
        (Colab)                                                   |
                                                    hand-check of 200 reviews
                                                                  |
              analysis queries  ->  summary tables  ->  Google Sheets  ->  Looker Studio
                                                                  |
                                                  BigQuery ML model (unhappy or not)
```

1. **Collect:** public reviews (Nigeria, English) from 5 apps, 159,428 in total, with the same date window for every app.
2. **Clean:** removed empty reviews, kept reviews of at least 20 characters in Latin script (77,099 reviews), added helper columns (text length, reply time, month).
3. **Tag complaints with rules:** keyword rules (regular expressions) assign each review one complaint type, in a fixed priority order. The rules went through three versions.
4. **Check the rules by hand:** I labelled 200 reviews myself and compared.
5. **Analyse:** unhappy rates, complaint groups, monthly trend, spike days, replies, app versions.
6. **Model:** a BigQuery ML logistic regression that predicts unhappy (1-2 stars) from words and word pairs.
7. **Visualise:** five summary tables exported to Google Sheets and charted in Looker Studio.

### How accurate are the complaint tags? (honest numbers)

|Check|Result|
|-|-|
|Rules v3 on the 100 reviews used to tune them|90%|
|Rules v3 on 100 **untouched** reviews|**61%** (16 exact labels)|
|Same untouched reviews, by **broad group** (7 groups)|**69%**|

The 90% was overfitting: I tuned the rules to the same reviews I scored them on. I stopped tuning and report the untouched result. That is why the dashboard uses broad groups, and why I read small differences between apps with care. About 10% to 20% of each app's unhappy reviews are tagged "other" because the rules could not read them.

### The model

||Precision|Recall|F1|Accuracy|ROC AUC|
|-|-|-|-|-|-|
|Model A (trained on all reviews)|0.719|0.636|0.675|0.900|0.867|
|**Model B (without wrong-star reviews), final**|**0.741**|**0.667**|**0.702**|**0.908**|**0.883**|

* Test set: 14,762 reviews the model never saw. Train: 58,912.
* Only 16% of reviews are unhappy, so always guessing "happy" scores 84% accuracy and catches nothing. That is why I judge it on precision and recall, not accuracy.
* Removing wrong-star reviews from training made the model better on both a clean and the full test set.
* Plain English: it catches about 2 in 3 unhappy reviews, and when it says "unhappy" it is right about 3 times in 4.

## Limits (please read)

* **Reviews are not all users.** Only people who chose to write are counted, and only on Google Play (Android).
* **Only English reviews of 20+ characters in Latin script** were analysed, which leaves out short reviews and local-language ones.
* **Complaint tags are about 61% right (exact) and 69% (broad groups).** Treat big gaps as real and small gaps as noise.
* **Wrong-star reviews exist.** I removed those with clearly positive text, but some may remain.
* **3-star reviews were left out of the model** because they are mixed, so the model is tested only on clear cases. Its score would likely be lower on in-between reviews.
* **Outages are inferred from reviews.** The companies have not confirmed any of the bad days.
* **The "insurance" story is what reviewers report.** I can't verify whether they agreed to the plan.
* **No causes are claimed.** For example, slow replies and high unhappy rates go together at Palmpay, but I can't say one causes the other.

## Privacy

Only public reviews were used. Developer replies contain user names, so **raw data, replies and review text are not in this repository** and no user is named. Quotes are paraphrased or kept short and anonymous.

## Repository

```
sql/        11 numbered SQL files, in the order they were run
colab/      the Python script that collects the reviews
data/       the five summary tables behind the dashboard (CSV)
images/     banner and dashboard screenshots
HOW\_TO\_REBUILD.md   full method, definitions, data dictionary and rebuild steps
```

## Skills shown

* **BigQuery SQL:** CTEs, window functions, `REGEXP\_CONTAINS` and `REGEXP\_EXTRACT\_ALL`, `UNNEST`, `APPROX\_QUANTILES`, conditional aggregation, deterministic sampling with `FARM\_FINGERPRINT` ·
* **BigQuery ML:** logistic regression, train/test split, precision, recall, F1, class weights ·
* **Method:** hand-labelled validation, honest accuracy reporting, wrong-label handling, rate-based comparison ·
* **Tools:** Python (google-play-scraper), Google Sheets, Looker Studio ·
* **Free-tier discipline:** the whole project ran inside the BigQuery Sandbox (no billing).

### 👋 About Me

**Mowaninuola Umarudeen** — data analyst based in Nigeria.

**🛠️ Tools & Skills:** PostgreSQL · MySQL · BigQuery · Python · Excel · Power BI · Tableau · Looker Studio · AI tools

**📬 Connect**
- 💼 [LinkedIn](https://www.linkedin.com/in/mowaninuolaumarudeen/)
- 📧 [mowatheanalyst@gmail.com](mailto:mowatheanalyst@gmail.com)

