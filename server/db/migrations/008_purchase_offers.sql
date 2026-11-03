UPDATE animals
SET auction_end_at = created_at + make_interval(days => auction_duration)
WHERE sale_type = 'auction' AND auction_end_at IS NULL;

ALTER TABLE animals DROP COLUMN IF EXISTS bid_increment;

ALTER TABLE animals
    ADD CONSTRAINT animals_auction_end_at_check
    CHECK (sale_type <> 'auction' OR auction_end_at IS NOT NULL);

CREATE TABLE purchase_offers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    animal_id UUID NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
    seller_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    admin_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    asking_price NUMERIC(14, 2) NOT NULL CHECK (asking_price > 0),
    status TEXT NOT NULL DEFAULT 'pending' CHECK (
        status IN ('pending', 'accepted', 'rejected', 'completed', 'cancelled')
    ),
    responded_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX purchase_offers_active_animal_uq
    ON purchase_offers (animal_id)
    WHERE status IN ('pending', 'accepted');
CREATE INDEX purchase_offers_seller_created_idx
    ON purchase_offers (seller_id, created_at DESC);
CREATE INDEX purchase_offers_admin_created_idx
    ON purchase_offers (admin_id, created_at DESC);

CREATE TABLE animal_purchases (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    animal_id UUID NOT NULL UNIQUE REFERENCES animals(id) ON DELETE RESTRICT,
    offer_id UUID NOT NULL UNIQUE REFERENCES purchase_offers(id) ON DELETE RESTRICT,
    seller_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    admin_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    amount NUMERIC(14, 2) NOT NULL CHECK (amount > 0),
    confirmed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX animal_purchases_seller_confirmed_idx
    ON animal_purchases (seller_id, confirmed_at DESC);
