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

## What I've done so far

- **Loaded** 9 raw tables (about 1.5 million rows) into Google BigQuery and checked that every table loaded fully
- **Built a master table** that joins 5 tables into one clean row per delivered order, with new delivery columns (`days_late`, `is_late`)
- **Checked the data** for duplicates and missing values before building on it
- **Measured the business**: headline KPIs, late deliveries by state and by seller, monthly trends
- **Answered a key business question**: how late deliveries affect customer review scores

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
| 4 | Business metrics (KPIs, delays, reviews, trends) | ✅ Done |
| 5 | Cohort and funnel analysis | ⏳ Next |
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

### Step 4: Business metrics

Now that the data is clean, Step 4 asks the questions a manager would ask first. Each query reads from `orders_master`.

#### 4a. Overall KPIs → [`sql/04a_overall_kpis.sql`](sql/04a_overall_kpis.sql)
- **Why:** Gives the big picture: how big the business is and how well it delivers.
- **How it works:** Calculates one row of headline numbers: orders, customers, revenue, average order value, late rate, delivery time and review score. It also finds the share of customers who ordered more than once.
- **Helps later:** These become the KPI cards on the dashboard. The repeat-customer rate shows why customer value (CLTV) matters.

![Overall KPIs in BigQuery](images/04a_overall_kpis.png)

#### 4b. Late deliveries by state → [`sql/04b_delay_by_state.sql`](sql/04b_delay_by_state.sql)
- **Why:** Delays are rarely spread evenly. Finding *where* they happen shows where to fix logistics first.
- **How it works:** Groups orders by the customer's state and compares the late rate, actual vs. promised delivery time, and review score. States with fewer than 100 orders are left out, because a handful of orders can give a misleading percentage.
- **Helps later:** Feeds the delay map on the dashboard. The customer's state becomes a feature in the late-delivery model.

![Late deliveries by state in BigQuery](images/04b_delay_by_state.png)

#### 4c. Late deliveries by seller → [`sql/04c_delay_by_seller.sql`](sql/04c_delay_by_seller.sql)
- **Why:** Some delays start with the seller, through slow packing or a late handover to the courier. This checks whether a small group of sellers causes a big share of the problem.
- **How it works:** Joins `orders_master` to `sellers` to get each seller's state, then ranks sellers with at least 50 orders by their late rate.
- **Helps later:** Seller state becomes a feature in the late-delivery model, and a "worst sellers" table goes on the dashboard.

![Late deliveries by seller in BigQuery](images/04c_delay_by_seller.png)

#### 4d. Do late deliveries hurt reviews? → [`sql/04d_late_vs_reviews.sql`](sql/04d_late_vs_reviews.sql)
- **Why:** This is the key business question. If late orders get bad reviews, a delay costs more than one order, because unhappy customers may not come back.
- **How it works:** Puts each order into a group by how early or late it arrived (10+ days early, on time, 1–3 days late, 4–7 days late, 8+ days late). It then compares the average review score and the share of bad (1–2 star) and 5-star reviews in each group.
- **Helps later:** This is the main reason to build the late-delivery model in Step 9.

![Late deliveries vs. review scores in BigQuery](images/04d_late_vs_reviews.png)

#### 4e. Monthly trend → [`sql/04e_monthly_trend.sql`](sql/04e_monthly_trend.sql)
- **Why:** Shows how the business changed over time, and whether delivery got worse in busy months.
- **How it works:** Groups orders by the month they were placed and tracks orders, revenue, late rate and delivery time. The first months (late 2016) and the last month have very few orders, so read them with care.
- **Helps later:** Becomes the trend chart on the dashboard.

![Monthly trend in BigQuery](images/04e_monthly_trend.png)

---

## Key findings

**The business at a glance** (Step 4a, Sep 2016 – Aug 2018)

| KPI | Value |
|---|---|
| Delivered orders | 96,470 |
| Customers | 93,350 |
| Revenue | 15.4 million BRL |
| Average order value | 159.86 BRL |
| Orders delivered late | 6.8% |
| Average delivery time | 12.5 days |
| Average promised time | 24.4 days |
| Average delay (late orders only) | 10.6 days |
| Average review score | 4.16 / 5 |
| Customers who ordered more than once | 3.0% |

- **Deliveries are usually early, but very late when they miss.** Olist promises about 24 days and delivers in about 12. When an order *is* late, it arrives about 10 days after the promise.
- **Almost every customer buys only once.** Only 3% come back, so keeping customers is the biggest growth opportunity. This is why the project looks at customer segments and lifetime value.

**Late deliveries by state** (Step 4b)
- The worst state, **AL**, has **21.4%** of orders late, about 3 times the 6.8% average. Its average review is also lower (3.85 vs 4.16).
- MA (17.4%) and SE (15.2%) come next. All three are in north-eastern Brazil.

**Late deliveries by seller** (Step 4c)
- The worst seller (in PR) delivers **30.6%** of orders late, takes 26 days on average, and has a review score of only **3.18**.
- One seller in MA is a large problem: **389 orders** with 19% late. Fixing a few high-volume sellers like this would help the most customers.
- Sellers with more late deliveries generally get lower reviews (around 3.1–3.9, vs 4.16 overall).

**Do late deliveries hurt reviews? Yes, sharply.** (Step 4d)

| Delivery | Orders | Avg review | Bad reviews (1–2★) | 5-star reviews |
|---|---|---|---|---|
| 10+ days early | 61,523 | 4.32 | 8.9% | 63.9% |
| On time (0–9 days early) | 27,920 | 4.22 | 10.1% | 58.5% |
| 1–3 days late | 1,852 | 3.29 | 32.2% | 33.2% |
| 4–7 days late | 1,748 | 2.11 | 67.6% | 14.1% |
| 8+ days late | 2,781 | **1.70** | **79.2%** | 7.0% |

- **Even a small delay hurts.** Arriving just 1–3 days late drops the average review from 4.22 to 3.29, and bad reviews more than triple (10% → 32%).
- **Very late orders are almost always rated badly.** At 8+ days late, 4 out of 5 customers give 1–2 stars.
- **The cost goes beyond one order.** Since only 3% of customers return, an unhappy first experience may mean that customer never comes back. (The Experiment Lab project tests this properly.) This is why Step 9 builds a model to flag likely-late orders before they ship.

**Monthly trend** (Step 4e)
- **Revenue grew fast through 2017,** from almost nothing in late 2016 to about **1 million BRL per month** by early 2018.
- **The biggest month was November 2017** (about 1.15 million BRL), likely Black Friday.
- **Growth then levelled off** at about 1.0–1.1 million BRL per month through mid-2018.

*More findings are added as each step is finished.*

---

## Proof of GCP work

All SQL runs in **Google BigQuery**. Screenshots from the project are in [`images/`](images/):
- [Row counts for all 9 tables](images/01_row_counts_result.png)
- [Schema of the `orders_master` table](images/02_orders_master_schema.png)
- Step 4 results: [KPIs](images/04a_overall_kpis.png) · [by state](images/04b_delay_by_state.png) · [by seller](images/04c_delay_by_seller.png) · [late vs. reviews](images/04d_late_vs_reviews.png) · [monthly trend](images/04e_monthly_trend.png)

The Looker Studio dashboard link will be added in Step 10.

---

## Skills shown

Python · SQL · Google BigQuery · PySpark · ETL and data pipelines · Data cleaning · Cohort and funnel analysis · Customer segmentation · Clustering (K-means) · PCA · Customer lifetime value (CLTV) · Classification (logistic regression, XGBoost) · BigQuery ML · Dashboards (Looker Studio) · Business metrics

---

## Repo structure

```
delivery-customer-intelligence/
├── README.md
├── sql/            ← BigQuery queries, run in number order (01 → 04e)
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
