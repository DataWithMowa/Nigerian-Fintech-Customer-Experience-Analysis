# \# How to rebuild this project

# 

# Your BigQuery tables in the free sandbox are deleted after about 60 days.

# If that happens, these steps make everything again. The SQL files in this

# folder are the real project, so nothing is lost.

# 

# \## Before you start

# 

# You need:

# \- A Google account

# \- BigQuery (the free sandbox is fine)

# \- Google Colab

# \- The original `raw\_reviews.csv` file. Use the same file as before, so the

# &#x20; numbers match. A new collection gives slightly different numbers.

# 

# \## Step 1: Get the reviews

# 

# 1\. Open Google Colab.

# 2\. Copy the code from `colab/01\_collect\_reviews.py` into it and run it.

# 3\. It makes a file called `raw\_reviews.csv`. Download it.

# 

# Keep this file private. The developer replies inside it can have user names,

# so never put it on GitHub.

# 

# \## Step 2: Put the reviews in BigQuery

# 

# 1\. Open BigQuery and make a new dataset called `fintech\_reviews`.

# 2\. Click the three dots next to the dataset, then "Create table".

# 3\. Upload `raw\_reviews.csv`. Name the table `raw\_reviews`.

# 4\. Tick "Auto detect" for the columns.

# 5\. Open "Advanced options" and tick "Quoted newlines". Some reviews have

# &#x20;  line breaks, and this stops them from breaking the table.

# 

# \## Step 3: Run the SQL files in order

# 

# 1\. Open the file `sql/01\_data\_checks.sql`, copy everything, and paste it

# &#x20;  into a new BigQuery query tab.

# 2\. Click Run. Wait until it finishes.

# 3\. Do the same with 02, then 03, and so on up to 11.

# 

# Tips:

# \- Each file has a short note at the top saying what it does.

# \- If a file has many queries, select one query and click Run. Then do the next.

# \- The queries that start with CREATE make the tables and models. The others

# &#x20; just show results.

# 

# \## Files you can skip

# 

# Files 06 and 08 check how accurate the complaint rules are. They need a table

# called `hand\_labels`, which comes from labelling 200 reviews by hand. If you

# do not have it, skip 06 and 08. Everything else still works.

# 

# \## The model

# 

# File 10 builds the prediction model. You do not need any extra step.

# 

# \## Privacy

# 

# Do not publish raw reviews, developer replies, or the results of queries that

# print review text. The files say which queries do this.

