# Delivery Customer Intelligence on GCP

**Business question:** Which customers matter most to a delivery business, and how much do late deliveries hurt them?

This project uses real e-commerce delivery data on **Google Cloud (BigQuery)** to:
1. Find out how often orders arrive late, and where
2. Group customers into segments (RFM + K-means)
3. Predict each customer's lifetime value (CLTV)
4. Predict which orders will arrive late
5. Show everything in a Looker Studio dashboard

Every step is explained in plain language, so you can follow along even if you are new to SQL or data science.

---

## Pipeline

```
Kaggle CSVs ──► BigQuery (SQL) ──► Colab (PySpark, Python) ──► BigQuery ML / XGBoost ──► Looker Studio
   raw data      clean + join        features, segments, CLTV      late-delivery model        dashboard
```

| Step | Tool |
|---|---|
| Data warehouse + SQL | Google BigQuery |
| Python, PySpark, ML | Google Colab |
| Late-delivery model | BigQuery ML + XGBoost |
| Dashboard | Looker Studio |

---

## Progress

| # | Step | Status |
|---|---|---|
| 1 | Load the data into BigQuery and check it | ✅ Done |
| 2 | Build the master table (one row per order) | ✅ Done |
| 3 | Check the master table | ✅ Done |
| 4 | Business metrics (delays, reviews) | ⏳ Next |
| 5 | Cohort and funnel analysis | ⬜ |
| 6 | Customer features with PySpark | ⬜ |
| 7 | Customer segments (RFM + K-means + PCA) | ⬜ |
| 8 | Customer lifetime value (BG/NBD + Gamma-Gamma) | ⬜ |
| 9 | Late-delivery prediction model | ⬜ |
| 10 | Looker Studio dashboard | ⬜ |

---

## Data

**Olist Brazilian E-Commerce dataset** ([Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)): about 100,000 real orders from 2016–2018, split across 9 tables.

| Table | What it holds | Rows |
|---|---|---|
| `orders` | One row per order: status and dates | 99,441 |
| `customers` | Who placed each order and where they live | 99,441 |
| `order_items` | One row per item in an order: product, seller, price | 112,650 |
| `payments` | How each order was paid | 103,886 |
| `reviews` | Customer rating (1–5) and comment | 99,224 |
| `products` | Product category, weight and size | 32,951 |
| `sellers` | Seller location | 3,095 |
| `geolocation` | Zip code → latitude/longitude | 1,000,163 |
| `category_translation` | Portuguese → English category names | 71 |

### How the tables connect

Each table holds one part of an order's story. They share ID columns, which act like links.

**Example: a customer buys 2 shirts.**
- `customers` stores who they are
- `orders` stores the order and its dates
- `order_items` has 2 rows, one per shirt, with the product, seller and price
- `payments` stores how they paid, and `reviews` stores their rating

```
customers ──customer_id──► orders ◄──order_id── order_items ──product_id──► products
                              │                      │
                          order_id               seller_id
                              ▼                      ▼
                     payments, reviews            sellers
```

| To connect… | use this column |
|---|---|
| customers ↔ orders | `customer_id` |
| orders ↔ order_items, payments, reviews | `order_id` |
| order_items ↔ products | `product_id` |
| order_items ↔ sellers | `seller_id` |

**Note:** `customer_id` changes with every order. To follow the same person across many orders, use `customer_unique_id`.

---

## Step by step

### Step 1: Load the data and check it → [`sql/01_row_counts.sql`](sql/01_row_counts.sql)

- **Why:** Before any analysis, make sure all 9 tables loaded fully. A failed upload can silently drop rows.
- **How it works:** Counts the rows in every table and lists them together, so you can compare against the expected numbers.
- **Helps later:** Every later step trusts this data. If a table were missing rows, every result after it would be wrong.

![Row counts in BigQuery](images/01_row_counts_result.png)

**Extra: see how tables connect → [`sql/01b_explore_joins.sql`](sql/01b_explore_joins.sql)**
Follows a few orders across `orders`, `customers` and `order_items` using the shared IDs. This is a small preview of the joins used in Step 2.

### Step 2: Build the master table → [`sql/02_orders_master.sql`](sql/02_orders_master.sql)

- **Why:** The raw data is spread across many tables. Answering any question means joining them every time, which is slow and easy to get wrong.
- **How it works:**
  1. Shrinks `order_items`, `payments` and `reviews` to **one row per order**, so an order with 3 items isn't counted 3 times
  2. Joins them onto `orders` with `order_id`, and onto `customers` with `customer_id`
  3. Adds new columns that don't exist in the raw data:
     - `delivery_days`: how long delivery took
     - `promised_days`: how long the customer was told it would take
     - `days_late`: delivered date minus promised date (negative = early)
     - `is_late`: TRUE if it arrived after the promised date
  4. Keeps only delivered orders
- **Helps later:** This one table feeds every later step: delivery metrics, customer segments, CLTV, the late-delivery model and the dashboard.

**Think of it like cooking:** the 9 raw tables are the ingredients, and the master table is the prepared dish used in every later step.

| order | customer | state | days late | price | review |
|---|---|---|---|---|---|
| A1 | Customer 1 | SP | 3 | $50 | ⭐2 |
| A2 | Customer 2 | RJ | -2 | $80 | ⭐5 |

![orders_master schema in BigQuery](images/02_orders_master_schema.png)

### Step 3: Check the master table → [`sql/03_master_checks.sql`](sql/03_master_checks.sql)

- **Why:** A join mistake can create duplicates or lose rows. This catches problems early.
- **How it works:** Counts orders and customers, checks there are no duplicate orders, and calculates the late-delivery rate, average delivery time and missing values.
- **Helps later:** It gives the first headline numbers for the project (for example, the share of orders that arrive late) and confirms the table is safe to build on.

---

## Key findings

*Added as each step is finished.*

---

## Proof of GCP work

All SQL runs in **Google BigQuery**. Screenshots from the project are in [`images/`](images/):
- [Row counts for all 9 tables](images/01_row_counts_result.png)
- [Schema of the `orders_master` table](images/02_orders_master_schema.png)

The Looker Studio dashboard link will be added in Step 10.

---

## Skills shown

Python · SQL · Google BigQuery · PySpark · ETL and data pipelines · Data cleaning · Cohort and funnel analysis · Customer segmentation · Clustering (K-means) · PCA · Customer lifetime value (CLTV) · Classification (logistic regression, XGBoost) · BigQuery ML · Dashboards (Looker Studio) · Business metrics

---

## Repo structure

```
delivery-customer-intelligence/
├── README.md
├── sql/            ← BigQuery queries, run in number order
├── images/         ← screenshots from BigQuery (and later the dashboard)
├── notebooks/      ← Colab notebooks (from Step 6)
└── dashboard/      ← dashboard link and screenshots (Step 10)
```

---

## How to reproduce

1. Open the [BigQuery sandbox](https://console.cloud.google.com/bigquery) (free, no credit card).
2. Create a project and a dataset called `olist`.
3. Upload the 9 Olist CSVs as tables. For `reviews`, tick **Allow quoted newlines** under Advanced options.
4. In each SQL file, replace `delivery-intel-516705` with your own project ID.
5. Run the files in `sql/` in number order.

**Note:** sandbox tables are deleted automatically after 60 days. Because every step is saved as SQL here, the whole project can be rebuilt in a few minutes.
