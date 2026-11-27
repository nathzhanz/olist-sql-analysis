import pandas as pd, sqlite3, os

raw = 'raw/'
db = 'olist.db'
if os.path.exists(db):
    os.remove(db)
con = sqlite3.connect(db)

names = {
    'olist_customers_dataset': 'customers',
    'olist_geolocation_dataset': 'geolocation',
    'olist_order_items_dataset': 'order_items',
    'olist_order_payments_dataset': 'order_payments',
    'olist_order_reviews_dataset': 'order_reviews',
    'olist_orders_dataset': 'orders',
    'olist_products_dataset': 'products',
    'olist_sellers_dataset': 'sellers',
    'product_category_name_translation': 'category_translation',
}

nums = {
    'order_items': ['order_item_id', 'price', 'freight_value'],
    'order_payments': ['payment_sequential', 'payment_installments', 'payment_value'],
    'order_reviews': ['review_score'],
    'products': ['product_name_lenght', 'product_description_lenght', 'product_photos_qty',
                 'product_weight_g', 'product_length_cm', 'product_height_cm', 'product_width_cm'],
}

for f, t in names.items():
    if t == 'geolocation':
        continue  # not needed for the five questions
    df = pd.read_csv(raw + f + '.csv', dtype=str, keep_default_na=False, na_values=[''])
    for c in nums.get(t, []):
        df[c] = pd.to_numeric(df[c])
    df.to_sql(t, con, index=False)
    print(t, len(df))
con.commit()

for q in [
    "create index ix_oi_order on order_items(order_id)",
    "create index ix_oi_prod on order_items(product_id)",
    "create index ix_pay_order on order_payments(order_id)",
    "create index ix_rev_order on order_reviews(order_id)",
    "create index ix_ord_cust on orders(customer_id)",
    "create index ix_cust_uid on customers(customer_unique_id)",
]:
    con.execute(q)
con.execute("vacuum")
con.commit()
