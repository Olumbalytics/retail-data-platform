# Supabase Source Profile

Generated: 2026-12-03T22:42:17.057419+00:00

## Table availability

Expected tables: 7
Tables found: 7

## Record counts

| Table | Records |
|---|---:|
| customers | 310 |
| addresses | 465 |
| categories | 8 |
| products | 48 |
| orders | 1,500 |
| order_items | 3,651 |
| payments | 1,583 |

## Column information

### customers

| Column | Data type | Nullable |
|---|---|---|
| customer_id | bigint | NO |
| first_name | text | NO |
| last_name | text | NO |
| email | text | YES |
| phone | text | YES |
| signup_date | date | NO |
| is_active | boolean | NO |
| created_at | timestamp with time zone | NO |
| updated_at | timestamp with time zone | NO |

### addresses

| Column | Data type | Nullable |
|---|---|---|
| address_id | bigint | NO |
| customer_id | bigint | NO |
| address_type | text | NO |
| address_line | text | NO |
| city | text | NO |
| state | text | NO |
| country | text | NO |
| postal_code | text | YES |
| is_default | boolean | NO |
| created_at | timestamp with time zone | NO |
| updated_at | timestamp with time zone | NO |

### categories

| Column | Data type | Nullable |
|---|---|---|
| category_id | integer | NO |
| category_name | text | NO |
| description | text | YES |
| created_at | timestamp with time zone | NO |
| updated_at | timestamp with time zone | NO |

### products

| Column | Data type | Nullable |
|---|---|---|
| product_id | bigint | NO |
| category_id | integer | NO |
| sku | text | NO |
| product_name | text | NO |
| unit_price | numeric | NO |
| cost_price | numeric | YES |
| is_active | boolean | NO |
| created_at | timestamp with time zone | NO |
| updated_at | timestamp with time zone | NO |

### orders

| Column | Data type | Nullable |
|---|---|---|
| order_id | bigint | NO |
| customer_id | bigint | NO |
| shipping_address_id | bigint | YES |
| order_date | timestamp with time zone | NO |
| status | text | NO |
| total_amount | numeric | NO |
| created_at | timestamp with time zone | NO |
| updated_at | timestamp with time zone | NO |

### order_items

| Column | Data type | Nullable |
|---|---|---|
| order_item_id | bigint | NO |
| order_id | bigint | NO |
| product_id | bigint | NO |
| quantity | integer | NO |
| unit_price | numeric | NO |
| discount_pct | numeric | NO |
| created_at | timestamp with time zone | NO |
| updated_at | timestamp with time zone | NO |

### payments

| Column | Data type | Nullable |
|---|---|---|
| payment_id | bigint | NO |
| order_id | bigint | NO |
| payment_method | text | NO |
| payment_status | text | NO |
| amount | numeric | NO |
| transaction_ref | text | YES |
| paid_at | timestamp with time zone | YES |
| created_at | timestamp with time zone | NO |
| updated_at | timestamp with time zone | NO |
