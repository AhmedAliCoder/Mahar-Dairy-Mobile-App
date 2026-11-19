CREATE TABLE payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
    buyer_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    seller_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    method TEXT NOT NULL CHECK (
        method IN ('jazzcash_demo', 'easypaisa_demo', 'cod')
    ),
    status TEXT NOT NULL CHECK (
        status IN ('pending', 'paid', 'failed', 'refunded', 'cod_pending', 'cod_collected')
    ),
    amount NUMERIC(14, 2) NOT NULL CHECK (amount > 0),
    commission NUMERIC(14, 2) NOT NULL DEFAULT 0 CHECK (commission >= 0),
    total_amount NUMERIC(14, 2) NOT NULL CHECK (total_amount > 0),
    transaction_id TEXT NOT NULL UNIQUE,
    is_demo BOOLEAN NOT NULL DEFAULT TRUE CHECK (is_demo = TRUE),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (total_amount = amount + commission)
);

CREATE INDEX payments_buyer_created_idx ON payments (buyer_id, created_at DESC);
CREATE INDEX payments_seller_created_idx ON payments (seller_id, created_at DESC);
CREATE INDEX payments_order_created_idx ON payments (order_id, created_at DESC);
CREATE INDEX payments_status_created_idx ON payments (status, created_at DESC);
CREATE UNIQUE INDEX payments_one_active_per_order_uq
    ON payments (order_id)
    WHERE status IN ('pending', 'cod_pending');
