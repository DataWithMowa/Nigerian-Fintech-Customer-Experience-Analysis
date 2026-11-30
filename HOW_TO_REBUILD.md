# Nigerian Fintech Customer Experience Analysis

A data analytics and machine learning pipeline built with **Google Colab** and **BigQuery** to analyze customer reviews, classify complaints, and predict customer sentiment across Nigerian fintech apps.

> **Note on BigQuery Sandbox:** Tables in the free BigQuery sandbox expire after **60 days**. Because all core transformations and models are saved as SQL scripts in this repository, you can rebuild the entire project from scratch at any time using the guide below.

---

## Repository Structure

* **`colab/`** — Python scripts for collecting app review data.
* **`sql/`** — Numbered BigQuery SQL scripts (`01` through `11`) for data cleaning, rule-based complaint classification, validation, and ML modeling.
* **`data/`** — Supporting reference files (raw review datasets are excluded for privacy).
* **`HOW_TO_REBUILD.md`** — Detailed step-by-step reconstruction notes.

---

## Prerequisites

Before running this project, make sure you have:
* A **Google Account**
* Access to **Google BigQuery** (the free sandbox tier works)
* Access to **Google Colab**
* **Your original `raw_reviews.csv` file** *(recommended if you want to reproduce the exact metrics; generating a fresh dataset will produce slightly different numbers)*

---

## How to Rebuild the Project

### Step 1: Collect the Reviews (Skip if using existing CSV)
1. Open **Google Colab**.
2. Copy the code from `colab/01_collect_reviews.py` into a notebook cell and run it.
3. Download the generated `raw_reviews.csv` file to your computer.

> **Privacy Warning:** Keep `raw_reviews.csv` private. Developer replies can contain personal usernames—**never upload this file to GitHub**.

### Step 2: Load Data into BigQuery
1. Open **Google BigQuery** and create a new dataset named `fintech_reviews`.
2. Click the three dots (`⋮`) next to `fintech_reviews` and select **Create table**.
3. Upload `raw_reviews.csv` and name the destination table `raw_reviews`.
4. Under **Schema**, check **Auto detect**.
5. Expand **Advanced options** and check **Quoted newlines** *(this prevents multi-line customer reviews from breaking rows)*.
6. Click **Create table**.

### Step 3: Execute the SQL Pipeline in Order
1. Open `sql/01_data_checks.sql`, copy the entire script, and paste it into a new BigQuery query tab.
2. Click **Run** and wait for execution to finish.
3. Repeat this process sequentially for files **`02` through `11`**.

**Helpful Tips:**
* **Read the headers:** Every SQL file includes a brief comment at the top explaining its purpose.
* **Multi-query files:** If a script contains multiple statements, highlight one query at a time and click **Run** before moving to the next.
* **Tables vs. Previews:** Queries starting with `CREATE` build persistent tables or models; `SELECT` queries simply display inspection results.

---

## Script Notes & Exceptions

* **Optional Validation Scripts (`06` and `08`):** These scripts evaluate the accuracy of the complaint classification rules against a `hand_labels` table (created by manually labeling 200 reviews). If you do not have this table, **skip files `06` and `08`**—the rest of the pipeline will still run smoothly.
* **Machine Learning Model (`10`):** File `10` automatically trains and builds the prediction model inside BigQuery with no additional setup required.

---

## Data Privacy Policy

To protect user privacy, **do not publish**:
* Raw customer reviews (`raw_reviews.csv`)
* Developer replies
* Outputs from queries that print raw review text *(these queries are clearly labeled inside the SQL files)*
