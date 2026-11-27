# Olist E-Commerce: SQL Analysis

A SQL project on the public Olist Brazilian e-commerce dataset (Kaggle). It answers five business questions with SQLite queries and checks data quality before any number is reported.

**Data:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). 99,441 orders from Sep 2016 to Oct 2018, 8 tables loaded (the geolocation table is left out; no question needs it).
**Tools:** SQLite, SQL (JOIN, CTE, window functions), Python for loading the CSVs.

## Business questions and findings

| # | Question | Finding |
|---|----------|---------|
| 1 | Which categories bring the most revenue? | The top 10 categories make up 62.4% of item revenue. `health_beauty` leads with 9.3%, then `watches_gifts` (8.8%) and `bed_bath_table` (7.7%). |
| 2 | How did monthly revenue grow? | Revenue rose from about 112k (Jan 2017) to a peak of about 988k (Nov 2017), then moved in a flat band of roughly 830k to 980k through Aug 2018. |
| 3 | Where is delivery slow or late? | `SP` is fastest (8.8 days on average, 5.9% late). `MA` and `CE` have the highest late rates (19.7% and 15.3%). `PA` takes longest (23.8 days). |
| 4 | Does late delivery lower review scores? | Yes, strongly. Late orders average 2.57 stars and 54.1% score 1 or 2. On-time orders average 4.29 and 9.2% score 1 or 2. |
| 5 | How many customers come back? | Only 3.0% of customers (2,801 of 93,358) ordered more than once. They account for 6.1% of orders. |

## Screenshots

**Database structure (8 tables)**

![Database structure](images/db_structure.png)

**Q1. Revenue by category**

![Q1](images/q1_revenue.png)

**Q2. Monthly trend**

![Q2 part 1](images/q2_monthly1_trend.png.png)
![Q2 part 2](images/q2_monthly2_trend.png.png)

**Q3. Delivery by state**

![Q3 part 1](images/q3_delivery1_by_state.png)
![Q3 part 2](images/q3_delivery2_by_state.png.png)

**Q4. Late delivery vs review score**

![Q4](images/q4_late_vs_review.png)

**Q5. Repeat customers**

![Q5](images/q5_repeat_customers.png)

## Data quality issues found

- 814 review IDs repeat, and 547 orders have more than one review. Queries keep the most recent review per order, otherwise scores and counts are double counted.
- 775 orders have no item rows (603 are `unavailable`, 164 `canceled`), so they carry no revenue.
- 8 delivered orders have no delivery date. They are left out of delivery-time queries.
- 610 products have no category, and 2 categories have no English translation. Missing ones are grouped as `unknown`.
- `customer_id` is new for every order. Repeat buying has to be measured with `customer_unique_id`.

## Recommendations (for a business team)

1. **Track on-time delivery by state** and start with the worst states (MA, CE, BA, RJ). Late delivery is the clearest driver of bad reviews in this data.
2. **Add a promised-delivery buffer** in slow states so the estimate is realistic. Late is measured against the estimated date, so a more honest estimate also lowers the late rate.
3. **Treat retention as the open gap.** A 3.0% repeat rate suggests very little re-purchase. Test follow-ups after a good first delivery.

## Limits

- Revenue means item price only. Freight is excluded, and there is no cost or margin data.
- Only `delivered` orders are used in Q1, Q2, Q3 and Q5. Months before 2017-01 and after 2018-08 are partial and left out of the trend.
- Q3 only shows states with at least 500 delivered orders.
- Late vs review score shows a link, not a cause. Late orders may differ in other ways (distance, product type).
- The November 2017 peak fits a seasonal spike, but the data has no campaign column to confirm why.
- It is a public sample from 2016 to 2018, not the current market.

## Files

| File | What it is |
|------|------------|
| [Query results (Google Sheets)](https://docs.google.com/spreadsheets/d/14C3bsIWkPl3yxafep3Tv56ctt9E-Z-X3LhmkjaT3acI/edit?usp=sharing) | Query results, one sheet per question, with the SQL used |
| `olist_analysis.sql` | Data quality checks and the five analysis queries, with comments |
| `build_db.py` | Loads the CSVs into `olist.db` with numeric types and indexes |
| `Olist_SQL_Results.xlsx` | Query results, one sheet per question (add only if you upload it) |
| `images/` | Screenshots of the results |

## How to run

1. Download the dataset from Kaggle and put the CSVs in a `raw/` folder.
2. Run `python build_db.py` (needs `pandas`). It creates `olist.db`, about 90 MB, so the database is not stored in this repo.
3. Open `olist.db` in DB Browser for SQLite, go to **Execute SQL**, and paste a query from `olist_analysis.sql`.

## Author

Muhammad Naufal Athallah · [LinkedIn](https://www.linkedin.com/in/naufalthal) · [GitHub](https://github.com/nathzhanz)
