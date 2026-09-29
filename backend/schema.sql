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
  role            TEXT        NOT NULL DEFAULT 'buyer' CHECK (role IN ('buyer', 'admin')),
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

  status           TEXT        NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'sold', 'closed')),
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
