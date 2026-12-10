
DO $$
BEGIN

    -- Order-item fact: customer relationship
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fact_order_items_customer_key_fkey'
          AND conrelid = 'analytics.fact_order_items'::regclass
    ) THEN

        ALTER TABLE analytics.fact_order_items
        ADD CONSTRAINT fact_order_items_customer_key_fkey
        FOREIGN KEY (customer_key)
        REFERENCES analytics.dim_customer(customer_key);

    END IF;


    -- Order-item fact: product relationship
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fact_order_items_product_key_fkey'
          AND conrelid = 'analytics.fact_order_items'::regclass
    ) THEN

        ALTER TABLE analytics.fact_order_items
        ADD CONSTRAINT fact_order_items_product_key_fkey
        FOREIGN KEY (product_key)
        REFERENCES analytics.dim_product(product_key);

    END IF;


    -- Order-item fact: date relationship
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fact_order_items_order_date_key_fkey'
          AND conrelid = 'analytics.fact_order_items'::regclass
    ) THEN

        ALTER TABLE analytics.fact_order_items
        ADD CONSTRAINT fact_order_items_order_date_key_fkey
        FOREIGN KEY (order_date_key)
        REFERENCES analytics.dim_date(date_key);

    END IF;


    -- Payment fact: customer relationship
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fact_payments_customer_key_fkey'
          AND conrelid = 'analytics.fact_payments'::regclass
    ) THEN

        ALTER TABLE analytics.fact_payments
        ADD CONSTRAINT fact_payments_customer_key_fkey
        FOREIGN KEY (customer_key)
        REFERENCES analytics.dim_customer(customer_key);

    END IF;


    -- Payment fact: date relationship
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fact_payments_payment_date_key_fkey'
          AND conrelid = 'analytics.fact_payments'::regclass
    ) THEN

        ALTER TABLE analytics.fact_payments
        ADD CONSTRAINT fact_payments_payment_date_key_fkey
        FOREIGN KEY (payment_date_key)
        REFERENCES analytics.dim_date(date_key);

    END IF;

END $$;
