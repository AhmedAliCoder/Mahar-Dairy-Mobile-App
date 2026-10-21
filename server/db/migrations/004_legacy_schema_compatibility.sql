ALTER TABLE users
    ADD COLUMN IF NOT EXISTS email_verified BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE users
    DROP CONSTRAINT IF EXISTS users_role_check;

UPDATE users
SET role = 'user'
WHERE role IN ('buyer', 'seller');

ALTER TABLE users
    ALTER COLUMN role SET DEFAULT 'user';
ALTER TABLE users
    ADD CONSTRAINT users_role_check CHECK (role IN ('user', 'admin'));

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

ALTER TABLE animals
    ADD COLUMN IF NOT EXISTS vaccination_status TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS vaccination_details TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS breeding_info TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS moderation_note TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL;

ALTER TABLE animals
    ALTER COLUMN auction_duration DROP DEFAULT;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'public'
          AND table_name = 'animals'
          AND column_name = 'auction_duration'
          AND data_type = 'text'
    ) THEN
        ALTER TABLE animals
            ALTER COLUMN auction_duration TYPE INTEGER
            USING NULLIF(BTRIM(auction_duration), '')::INTEGER;
    END IF;
END
$$;

ALTER TABLE animals
    ALTER COLUMN auction_duration DROP NOT NULL,
    ALTER COLUMN status SET DEFAULT 'draft',
    DROP CONSTRAINT IF EXISTS animals_status_check;

UPDATE animals
SET status = 'approved'
WHERE status = 'active';

ALTER TABLE animals
    ADD CONSTRAINT animals_status_check CHECK (
        status IN ('draft', 'pending', 'approved', 'rejected', 'suspended', 'sold', 'closed')
    );

ALTER TABLE animals
    ADD CONSTRAINT animals_type_check CHECK (
        animal_type IN ('Cow', 'Buffalo', 'Goat', 'Sheep')
    ),
    ADD CONSTRAINT animals_start_price_positive_check CHECK (
        start_price IS NULL OR start_price > 0
    ),
    ADD CONSTRAINT animals_fixed_price_positive_check CHECK (
        fixed_price IS NULL OR fixed_price > 0
    ),
    ADD CONSTRAINT animals_discount_price_valid_check CHECK (
        discount_price IS NULL OR (discount_price > 0 AND discount_price < fixed_price)
    ),
    ADD CONSTRAINT animals_sale_price_shape_check CHECK (
        (sale_type = 'auction' AND start_price IS NOT NULL AND auction_duration IS NOT NULL)
        OR (sale_type = 'fixed' AND fixed_price IS NOT NULL)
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

DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'animals'
          AND column_name = 'main_image'
    ) THEN
        EXECUTE $migration$
            INSERT INTO animal_media (animal_id, media_type, file_path, position)
            SELECT id, 'main_image', main_image, 0
            FROM animals
            WHERE NULLIF(main_image, '') IS NOT NULL
            ON CONFLICT (animal_id, media_type, position) DO NOTHING
        $migration$;
    END IF;

    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'animals'
          AND column_name = 'extra_images'
    ) THEN
        EXECUTE $migration$
            INSERT INTO animal_media (animal_id, media_type, file_path, position)
            SELECT animals.id, 'image', image.file_path, image.position - 1
            FROM animals
            CROSS JOIN LATERAL
                unnest(animals.extra_images) WITH ORDINALITY AS image(file_path, position)
            WHERE NULLIF(image.file_path, '') IS NOT NULL
              AND image.position <= 32768
            ON CONFLICT (animal_id, media_type, position) DO NOTHING
        $migration$;
    END IF;

    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'animals'
          AND column_name = 'video_url'
    ) THEN
        EXECUTE $migration$
            INSERT INTO animal_media (animal_id, media_type, file_path, position)
            SELECT id, 'video', video_url, 0
            FROM animals
            WHERE NULLIF(video_url, '') IS NOT NULL
            ON CONFLICT (animal_id, media_type, position) DO NOTHING
        $migration$;
    END IF;
END
$$;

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

CREATE INDEX IF NOT EXISTS bids_animal_amount_created_idx
    ON bids (animal_id, amount DESC, created_at ASC);
