# Run in Google Colab. First cell: !pip install google-play-scraper
# Collects public Google Play reviews (country ng, English) for 5 apps, 1 Nov 2025 to 31 Oct 2026.
# PRIVACY: the output file has developer replies that can contain user names. Do NOT publish raw_reviews.csv.

from google_play_scraper import reviews, Sort
import pandas as pd
import time
from datetime import datetime

# Same time window for every app
START_DATE = datetime(2025, 11, 1)
END_DATE = datetime(2026, 10, 31, 23, 59, 59)

# Check each ID on the Play Store link before you run
apps = {
    "Opay": "team.opay.pay",
    "Palmpay": "com.transsnet.palmpay",
    "Kuda": "com.kudabank.app",
    "Moniepoint": "com.moniepoint.personal",
    "FairMoney": "com.fairmoney.fairmoney",
}

MAX_PER_APP = 200000  # high on purpose: the date window decides where it stops (use 400 for a test run)
rows = []

for app_name, app_id in apps.items():
    token = None
    count = 0
    reached_start = False

    while count < MAX_PER_APP and not reached_start:
        batch, token = reviews(
            app_id,
            lang="en",
            country="ng",
            sort=Sort.NEWEST,
            count=200,
            continuation_token=token,
        )
        if not batch:
            break

        for r in batch:
            posted = r["at"]
            if posted > END_DATE:
                continue              # too new, skip
            if posted < START_DATE:
                reached_start = True  # too old, we are done with this app
                break
            rows.append({
                "review_id": r["reviewId"],
                "app_name": app_name,
                "review_text": r["content"],
                "rating": r["score"],
                "review_date": posted,
                "thumbs_up_count": r["thumbsUpCount"],
                "app_version": r["reviewCreatedVersion"],
                "developer_reply": r["replyContent"],
                "reply_date": r["repliedAt"],
            })
            count += 1

        print(app_name, count)
        if token is None:
            break
        time.sleep(1)

df = pd.DataFrame(rows).drop_duplicates(subset="review_id")
df.to_csv("raw_reviews.csv", index=False)

print(df.shape)
print(df.groupby("app_name")["review_date"].agg(["count", "min", "max"]))

# Last cell (Colab): download the file
# from google.colab import files
# files.download('raw_reviews.csv')
