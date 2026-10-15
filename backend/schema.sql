-- Mahar Dairy Farm schema (PostgreSQL 13+)
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS users (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name       TEXT        NOT NULL,
  username        TEXT        NOT NULL,
  email           TEXT        NOT NULL,
  phone_number    TEXT        NOT NULL DEFAULT '',
  password_hash   TEXT        NOT NULL,
  profile_picture TEXT        NOT NULL DEFAULT '',
  role            TEXT        NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS users_email_uq    ON users (lower(email));
CREATE UNIQUE INDEX IF NOT EXISTS users_username_uq ON users (lower(username));

CREATE TABLE IF NOT EXISTS animals (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id         UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,

  animal_type      TEXT        NOT NULL,
  breed            TEXT        NOT NULL DEFAULT '',
  gender           TEXT        NOT NULL DEFAULT '',
  age              TEXT        NOT NULL DEFAULT '',
  color            TEXT        NOT NULL DEFAULT '',
  weight           TEXT        NOT NULL DEFAULT '',
  health           TEXT        NOT NULL DEFAULT '',
  milk             TEXT        NOT NULL DEFAULT '',
  lactation        TEXT        NOT NULL DEFAULT '',

  sale_type        TEXT        NOT NULL DEFAULT 'auction' CHECK (sale_type IN ('auction', 'fixed')),
  start_price      NUMERIC(14,2) CHECK (start_price >= 0),
  bid_increment    NUMERIC(14,2) CHECK (bid_increment >= 0),
  auction_duration TEXT        NOT NULL DEFAULT '',
  auction_end_at   TIMESTAMPTZ,
  fixed_price      NUMERIC(14,2) CHECK (fixed_price >= 0),
  discount_price   NUMERIC(14,2) CHECK (discount_price >= 0),

  city             TEXT        NOT NULL DEFAULT '',
  area             TEXT        NOT NULL DEFAULT '',
  description      TEXT        NOT NULL DEFAULT '',

  main_image       TEXT        NOT NULL DEFAULT '',
  extra_images     TEXT[]      NOT NULL DEFAULT '{}',
  video_url        TEXT        NOT NULL DEFAULT '',

  status           TEXT        NOT NULL DEFAULT 'pending'
                     CHECK (status IN ('pending', 'approved', 'rejected', 'suspended', 'sold', 'closed')),
  moderation_note  TEXT        NOT NULL DEFAULT '',
  reviewed_at      TIMESTAMPTZ,
  reviewed_by      UUID        REFERENCES users(id) ON DELETE SET NULL,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS animals_owner_idx   ON animals (owner_id);
CREATE INDEX IF NOT EXISTS animals_created_idx ON animals (created_at DESC);
CREATE INDEX IF NOT EXISTS animals_type_idx    ON animals (animal_type);
CREATE INDEX IF NOT EXISTS animals_status_idx  ON animals (status);

CREATE TABLE IF NOT EXISTS bids (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  animal_id  UUID          NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
  bidder_id  UUID          NOT NULL REFERENCES users(id)   ON DELETE CASCADE,
  amount     NUMERIC(14,2) NOT NULL CHECK (amount > 0),
  created_at TIMESTAMPTZ   NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS bids_animal_idx ON bids (animal_id, amount DESC);

CREATE TABLE IF NOT EXISTS orders (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  animal_id        UUID          NOT NULL REFERENCES animals(id) ON DELETE RESTRICT,
  buyer_id         UUID          NOT NULL REFERENCES users(id)   ON DELETE CASCADE,
  seller_id        UUID          NOT NULL REFERENCES users(id)   ON DELETE CASCADE,
  amount           NUMERIC(14,2) NOT NULL CHECK (amount > 0),
  status           TEXT          NOT NULL DEFAULT 'pending'
                     CHECK (status IN ('pending', 'paid', 'shipped', 'completed', 'cancelled', 'returned')),
  payment_method   TEXT          NOT NULL DEFAULT 'cod',
  shipping_name    TEXT          NOT NULL DEFAULT '',
  shipping_phone   TEXT          NOT NULL DEFAULT '',
  shipping_city    TEXT          NOT NULL DEFAULT '',
  shipping_address TEXT          NOT NULL DEFAULT '',
  notes            TEXT          NOT NULL DEFAULT '',
  created_at       TIMESTAMPTZ   NOT NULL DEFAULT now(),
  updated_at       TIMESTAMPTZ   NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS orders_buyer_idx  ON orders (buyer_id, created_at DESC);
CREATE INDEX IF NOT EXISTS orders_seller_idx ON orders (seller_id, created_at DESC);

CREATE TABLE IF NOT EXISTS cart_items (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  animal_id  UUID NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, animal_id)
);
CREATE INDEX IF NOT EXISTS cart_user_idx ON cart_items (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS conversations (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_a     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  user_b     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  animal_id  UUID REFERENCES animals(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (user_a <> user_b)
);
CREATE UNIQUE INDEX IF NOT EXISTS conversations_pair_uq
  ON conversations (LEAST(user_a, user_b), GREATEST(user_a, user_b), COALESCE(animal_id, '00000000-0000-0000-0000-000000000000'));

CREATE TABLE IF NOT EXISTS messages (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  sender_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  body            TEXT NOT NULL,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS messages_conv_idx ON messages (conversation_id, created_at);

CREATE TABLE IF NOT EXISTS notifications (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title      TEXT NOT NULL,
  body       TEXT NOT NULL DEFAULT '',
  type       TEXT NOT NULL DEFAULT 'general',
  is_read    BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS notifications_user_idx ON notifications (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS password_reset_tokens (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash TEXT NOT NULL,
  expires_at TIMESTAMPTZ NOT NULL,
  used_at    TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS password_reset_user_idx ON password_reset_tokens (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS complaints (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id     UUID        NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  against_user_id UUID                 REFERENCES users(id) ON DELETE SET NULL,
  animal_id       UUID                 REFERENCES animals(id) ON DELETE SET NULL,
  subject         TEXT        NOT NULL,
  body            TEXT        NOT NULL DEFAULT '',
  status          TEXT        NOT NULL DEFAULT 'open'
                    CHECK (status IN ('open', 'reviewing', 'resolved', 'dismissed')),
  admin_note      TEXT        NOT NULL DEFAULT '',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS complaints_status_idx ON complaints (status, created_at DESC);

-- Existing databases created with buyer/active constraints
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_role_check;
UPDATE users SET role = 'user' WHERE lower(role) IN ('buyer', 'seller');
ALTER TABLE users ALTER COLUMN role SET DEFAULT 'user';
ALTER TABLE users ADD CONSTRAINT users_role_check CHECK (role IN ('user', 'admin'));

ALTER TABLE animals DROP CONSTRAINT IF EXISTS animals_status_check;
UPDATE animals SET status = 'approved' WHERE status = 'active';
ALTER TABLE animals ADD COLUMN IF NOT EXISTS moderation_note TEXT NOT NULL DEFAULT '';
ALTER TABLE animals ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMPTZ;
ALTER TABLE animals ADD COLUMN IF NOT EXISTS reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL;
ALTER TABLE animals ALTER COLUMN status SET DEFAULT 'pending';
ALTER TABLE animals ADD CONSTRAINT animals_status_check
  CHECK (status IN ('pending', 'approved', 'rejected', 'suspended', 'sold', 'closed'));

ALTER TABLE orders ADD COLUMN IF NOT EXISTS payment_method TEXT NOT NULL DEFAULT 'cod';
ALTER TABLE orders ADD COLUMN IF NOT EXISTS shipping_name TEXT NOT NULL DEFAULT '';
ALTER TABLE orders ADD COLUMN IF NOT EXISTS shipping_phone TEXT NOT NULL DEFAULT '';
ALTER TABLE orders ADD COLUMN IF NOT EXISTS shipping_city TEXT NOT NULL DEFAULT '';
ALTER TABLE orders ADD COLUMN IF NOT EXISTS shipping_address TEXT NOT NULL DEFAULT '';
ALTER TABLE orders ADD COLUMN IF NOT EXISTS notes TEXT NOT NULL DEFAULT '';
ALTER TABLE orders DROP CONSTRAINT IF EXISTS orders_status_check;
ALTER TABLE orders ADD CONSTRAINT orders_status_check
  CHECK (status IN ('pending', 'paid', 'shipped', 'completed', 'cancelled', 'returned'));ALTER TABLE animals 
ADD COLUMN status VARCHAR(20) DEFAULT 'pending',
ADD COLUMN uploaded_by_role VARCHAR(20); -- 'admin' or 'buyer'
