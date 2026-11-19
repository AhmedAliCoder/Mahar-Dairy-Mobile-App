CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name TEXT NOT NULL,
    username TEXT NOT NULL,
    email TEXT NOT NULL,
    phone_number TEXT NOT NULL DEFAULT '',
    profile_picture TEXT NOT NULL DEFAULT '',
    password_hash TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
    email_verified BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS users_email_lower_unique
    ON users (LOWER(email));
CREATE UNIQUE INDEX IF NOT EXISTS users_username_lower_unique
    ON users (LOWER(username));

CREATE TABLE IF NOT EXISTS email_codes (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    purpose TEXT NOT NULL CHECK (purpose IN ('verify_email', 'reset_password')),
    code_hash TEXT NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    consumed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS email_codes_user_purpose_idx
    ON email_codes (user_id, purpose, expires_at DESC)
    WHERE consumed_at IS NULL;

CREATE TABLE IF NOT EXISTS animals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    animal_type TEXT NOT NULL CHECK (animal_type IN ('Cow', 'Buffalo', 'Goat', 'Sheep')),
    breed TEXT NOT NULL DEFAULT '',
    gender TEXT NOT NULL DEFAULT '',
    age TEXT NOT NULL DEFAULT '',
    color TEXT NOT NULL DEFAULT '',
    weight TEXT NOT NULL DEFAULT '',
    health TEXT NOT NULL DEFAULT '',
    vaccination_status TEXT NOT NULL DEFAULT '',
    vaccination_details TEXT NOT NULL DEFAULT '',
    milk TEXT NOT NULL DEFAULT '',
    lactation TEXT NOT NULL DEFAULT '',
    breeding_info TEXT NOT NULL DEFAULT '',
    calves JSONB NOT NULL DEFAULT '[]'::jsonb,
    ai_predicted_price NUMERIC(14, 2)
        CHECK (ai_predicted_price IS NULL OR ai_predicted_price > 0),
    ai_model_version TEXT,
    ai_prediction_date TIMESTAMPTZ,
    ai_predicted_health TEXT,
    ai_health_confidence NUMERIC(6, 5)
        CHECK (
            ai_health_confidence IS NULL OR
            (ai_health_confidence >= 0 AND ai_health_confidence <= 1)
        ),
    ai_health_model_version TEXT,
    ai_health_prediction_date TIMESTAMPTZ,
    sale_type TEXT NOT NULL CHECK (sale_type IN ('auction', 'fixed')),
    start_price NUMERIC(14, 2) CHECK (start_price > 0),
    auction_duration INTEGER CHECK (auction_duration > 0),
    auction_end_at TIMESTAMPTZ,
    fixed_price NUMERIC(14, 2) CHECK (fixed_price > 0),
    discount_price NUMERIC(14, 2) CHECK (
        discount_price > 0 AND discount_price < fixed_price
    ),
    city TEXT NOT NULL DEFAULT '',
    area TEXT NOT NULL DEFAULT '',
    description TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'draft' CHECK (
        status IN ('draft', 'pending', 'approved', 'rejected', 'suspended', 'reserved', 'sold', 'closed')
    ),
    moderation_note TEXT NOT NULL DEFAULT '',
    reviewed_at TIMESTAMPTZ,
    reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (
        (sale_type = 'auction' AND start_price IS NOT NULL AND auction_duration IS NOT NULL
            AND auction_end_at IS NOT NULL)
        OR (sale_type = 'fixed' AND fixed_price IS NOT NULL)
    ),
    CHECK (
        (ai_predicted_price IS NULL AND ai_model_version IS NULL AND ai_prediction_date IS NULL)
        OR
        (ai_predicted_price IS NOT NULL AND ai_model_version IS NOT NULL AND ai_prediction_date IS NOT NULL)
    ),
    CHECK (
        (
            ai_predicted_health IS NULL AND
            ai_health_confidence IS NULL AND
            ai_health_model_version IS NULL AND
            ai_health_prediction_date IS NULL
        )
        OR
        (
            ai_predicted_health IS NOT NULL AND
            ai_health_model_version IS NOT NULL AND
            ai_health_prediction_date IS NOT NULL
        )
    )
);

CREATE TABLE IF NOT EXISTS animal_media (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    animal_id UUID NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
    media_type TEXT NOT NULL CHECK (media_type IN ('main_image', 'image', 'video')),
    file_path TEXT NOT NULL,
    position SMALLINT NOT NULL DEFAULT 0 CHECK (position >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (animal_id, media_type, position)
);

CREATE UNIQUE INDEX IF NOT EXISTS animal_one_main_image_idx
    ON animal_media (animal_id)
    WHERE media_type = 'main_image';
CREATE UNIQUE INDEX IF NOT EXISTS animal_one_video_idx
    ON animal_media (animal_id)
    WHERE media_type = 'video';
CREATE INDEX IF NOT EXISTS animals_owner_created_idx
    ON animals (owner_id, created_at DESC);
CREATE INDEX IF NOT EXISTS animals_marketplace_idx
    ON animals (animal_type, city, created_at DESC)
    WHERE status = 'approved';
CREATE INDEX IF NOT EXISTS animals_status_created_idx
    ON animals (status, created_at DESC);
CREATE INDEX IF NOT EXISTS animal_media_listing_idx
    ON animal_media (animal_id, media_type, position);

CREATE TABLE IF NOT EXISTS bids (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    animal_id UUID NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
    bidder_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    amount NUMERIC(14, 2) NOT NULL CHECK (amount > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS bids_animal_amount_created_idx
    ON bids (animal_id, amount DESC, created_at ASC);

CREATE TABLE IF NOT EXISTS notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    body TEXT NOT NULL DEFAULT '',
    type TEXT NOT NULL DEFAULT 'general',
    related_entity_type TEXT NOT NULL DEFAULT '',
    related_entity_id UUID,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    dedupe_key TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS notifications_user_created_idx
    ON notifications (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS notifications_user_unread_idx
    ON notifications (user_id, created_at DESC)
    WHERE is_read = FALSE;
CREATE UNIQUE INDEX IF NOT EXISTS notifications_user_dedupe_uq
    ON notifications (user_id, dedupe_key)
    WHERE dedupe_key IS NOT NULL;

CREATE TABLE IF NOT EXISTS conversations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_a UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    user_b UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    animal_id UUID REFERENCES animals(id) ON DELETE SET NULL,
    last_message TEXT NOT NULL DEFAULT '',
    last_message_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (user_a <> user_b)
);

CREATE UNIQUE INDEX IF NOT EXISTS conversations_pair_context_uq
    ON conversations (
        LEAST(user_a, user_b),
        GREATEST(user_a, user_b),
        COALESCE(animal_id, '00000000-0000-0000-0000-000000000000')
    );
CREATE INDEX IF NOT EXISTS conversations_user_a_updated_idx
    ON conversations (user_a, updated_at DESC);
CREATE INDEX IF NOT EXISTS conversations_user_b_updated_idx
    ON conversations (user_b, updated_at DESC);

CREATE TABLE IF NOT EXISTS messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    sender_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    body TEXT NOT NULL CHECK (char_length(body) BETWEEN 1 AND 2000),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    read_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS messages_conversation_created_idx
    ON messages (conversation_id, created_at DESC);
CREATE INDEX IF NOT EXISTS messages_conversation_unread_idx
    ON messages (conversation_id, sender_id)
    WHERE read_at IS NULL;


CREATE TABLE IF NOT EXISTS orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    animal_id UUID NOT NULL REFERENCES animals(id) ON DELETE RESTRICT,
    buyer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    seller_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    amount NUMERIC(14, 2) NOT NULL CHECK (amount > 0),
    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'paid', 'shipped', 'completed', 'cancelled', 'returned')),
    payment_method TEXT NOT NULL DEFAULT 'cod',
    shipping_name TEXT NOT NULL DEFAULT '',
    shipping_phone TEXT NOT NULL DEFAULT '',
    shipping_city TEXT NOT NULL DEFAULT '',
    shipping_address TEXT NOT NULL DEFAULT '',
    notes TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS orders_buyer_idx ON orders (buyer_id, created_at DESC);
CREATE INDEX IF NOT EXISTS orders_seller_idx ON orders (seller_id, created_at DESC);
CREATE INDEX IF NOT EXISTS orders_animal_idx ON orders (animal_id);
CREATE INDEX IF NOT EXISTS orders_status_idx ON orders (status, created_at DESC);

CREATE TABLE IF NOT EXISTS payments (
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

CREATE INDEX IF NOT EXISTS payments_buyer_created_idx
    ON payments (buyer_id, created_at DESC);
CREATE INDEX IF NOT EXISTS payments_seller_created_idx
    ON payments (seller_id, created_at DESC);
CREATE INDEX IF NOT EXISTS payments_order_created_idx
    ON payments (order_id, created_at DESC);
CREATE INDEX IF NOT EXISTS payments_status_created_idx
    ON payments (status, created_at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS payments_one_active_per_order_uq
    ON payments (order_id)
    WHERE status IN ('pending', 'cod_pending');

CREATE TABLE IF NOT EXISTS purchase_offers (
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

CREATE UNIQUE INDEX IF NOT EXISTS purchase_offers_active_animal_uq
    ON purchase_offers (animal_id)
    WHERE status IN ('pending', 'accepted');
CREATE INDEX IF NOT EXISTS purchase_offers_seller_created_idx
    ON purchase_offers (seller_id, created_at DESC);
CREATE INDEX IF NOT EXISTS purchase_offers_admin_created_idx
    ON purchase_offers (admin_id, created_at DESC);

CREATE TABLE IF NOT EXISTS animal_purchases (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    animal_id UUID NOT NULL UNIQUE REFERENCES animals(id) ON DELETE RESTRICT,
    offer_id UUID NOT NULL UNIQUE REFERENCES purchase_offers(id) ON DELETE RESTRICT,
    seller_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    admin_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    amount NUMERIC(14, 2) NOT NULL CHECK (amount > 0),
    confirmed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS animal_purchases_seller_confirmed_idx
    ON animal_purchases (seller_id, confirmed_at DESC);

CREATE TABLE IF NOT EXISTS revoked_access_tokens (
    token_hash CHAR(64) PRIMARY KEY,
    expires_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX IF NOT EXISTS revoked_access_tokens_expires_at_idx
    ON revoked_access_tokens (expires_at);
