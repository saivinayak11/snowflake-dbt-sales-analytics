# Snowflake + dbt Sales Analytics Pipeline

An end-to-end analytics engineering pipeline built on the [Olist Brazilian E-Commerce dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) — ~99,000 real orders (2016–2018), modeled in Snowflake using dbt's layered architecture (staging → intermediate → marts).

## Business context

Olist is a Brazilian marketplace connector — it sits between small/medium sellers and major marketplaces (like Mercado Livre), handling multi-marketplace distribution. This project models the full order lifecycle: purchase → payment → delivery → customer review, to answer real business questions around sales performance, delivery reliability, and customer satisfaction.

## Key finding

Delivery lateness has a measurable, significant cost to customer satisfaction:

| Delivery status | Orders | Avg. review score |
|---|---|---|
| On-time | 88,658 | **4.29 / 5** |
| Late | 7,701 | **2.57 / 5** |
| Not delivered | 2,865 | **1.76 / 5** |

Late deliveries score **1.72 points lower** on average than on-time deliveries — a substantial, quantifiable business impact.

Additionally, ~8% of orders (7,827) are delivered late, averaging 8.9 days past the estimated delivery date, while on-time orders arrive on average 13.7 days *ahead* of estimate — suggesting Olist's delivery estimates are deliberately conservative.

## Architecture

Raw CSVs (9 tables) → Snowflake `RAW` schema → dbt staging (cleanup, renaming) → dbt intermediate (aggregation, joins) → dbt marts (business-facing dimensions & facts)

![Lineage graph](lineage_graph.png)

### Layers

**Staging** (`models/staging/`) — 9 models, one per raw source table. Light cleanup only: column renaming, typo fixes (e.g. `product_name_lenght` → `product_name_length`), no joins.

**Intermediate** (`models/intermediate/`) — 3 models. Solves the fan-out problem: `order_items` and `order_payments` both have multiple rows per order, so each is aggregated to one row per `order_id` *before* being joined together in `int_orders_joined`.

**Marts** (`models/marts/`) — 4 final models:
- `dim_customers` — keyed by `customer_id` (order-scoped) to match `fct_orders`, but carries `customer_unique_id` for person-level de-duplication
- `dim_products` — products with English category names, using `COALESCE` fallback logic for missing translations
- `fct_orders` — central fact table with delivery performance metrics (`delivery_days`, `delivery_delay_days`, `delivery_status`)
- `fct_reviews` — review scores joined to order delivery context

## Data quality findings & handling

- **`review_id` is not independently unique.** Olist sometimes sends one review survey covering multiple orders from the same checkout session. Discovered via a failing `unique` test (789 duplicate rows), root-caused by inspecting sample duplicates, and resolved with a composite uniqueness test on `(review_id, order_id)` instead.
- **~2 product categories had no English translation** (`pc_gamer`, a kitchen appliances category) and **610 products had no category at all.** Handled with `COALESCE(english_name, portuguese_name, 'uncategorized')` so no product ever shows a blank category downstream.
- **Validated join integrity end-to-end**: confirmed `int_orders_joined` row count matches `stg_orders` exactly (99,441 = 99,441), proving the `LEFT JOIN`s preserved every order with no drops or fan-out duplication.
- **Validated financial reconciliation**: confirmed `total_payment_value` matches `total_item_price + total_freight_value` across sampled orders, validating the aggregation logic in the intermediate layer.

## Testing

25 automated data tests across the pipeline (13 staging, 12 marts), including:
- `unique` / `not_null` on all primary keys
- A composite uniqueness test (via `dbt_utils`) on `stg_order_reviews`
- `relationships` tests validating referential integrity between facts and dimensions (no orphaned foreign keys)
- `accepted_values` test on `delivery_status` to catch unexpected categorical values

Run all tests:
```bash
dbt test
```

## Tech stack

- **Snowflake** — cloud data warehouse
- **dbt-core / dbt-snowflake** — transformation, testing, documentation
- **dbt_utils** — community package for extended testing (composite uniqueness)
- Python 3.11 (via isolated virtual environment)

## Project structure

```
models/
├── staging/          # 1:1 cleanup of raw sources
├── intermediate/      # aggregation + joins
└── marts/             # business-facing dimensions & facts
```

## Setup

1. Clone this repo
2. Load the Olist CSVs into a Snowflake `RAW` schema (9 tables — see `models/staging/sources.yml` for expected names)
3. Configure `profiles.yml` with your Snowflake connection details (not included — see `.gitignore`)
4. `dbt deps` — install `dbt_utils`
5. `dbt run` — build the full pipeline
6. `dbt test` — validate data integrity
7. `dbt docs generate && dbt docs serve` — view lineage graph and documentation

## License

MIT