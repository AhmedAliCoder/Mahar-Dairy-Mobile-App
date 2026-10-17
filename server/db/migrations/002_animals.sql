CREATE TABLE animals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    animal_type TEXT NOT NULL CHECK (
        animal_type IN ('Cow', 'Buffalo', 'Goat', 'Sheep')
    ),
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
    sale_type TEXT NOT NULL CHECK (sale_type IN ('auction', 'fixed')),
    start_price NUMERIC(14, 2) CHECK (start_price > 0),
    bid_increment NUMERIC(14, 2) CHECK (bid_increment >= 0),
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
        status IN ('draft', 'pending', 'approved', 'rejected', 'suspended', 'sold', 'closed')
    ),
    moderation_note TEXT NOT NULL DEFAULT '',
    reviewed_at TIMESTAMPTZ,
    reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (
        (sale_type = 'auction' AND start_price IS NOT NULL AND auction_duration IS NOT NULL)
        OR
        (sale_type = 'fixed' AND fixed_price IS NOT NULL)
    )
);

CREATE TABLE animal_media (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    animal_id UUID NOT NULL REFERENCES animals(id) ON DELETE CASCADE,
    media_type TEXT NOT NULL CHECK (media_type IN ('main_image', 'image', 'video')),
    file_path TEXT NOT NULL,
    position SMALLINT NOT NULL DEFAULT 0 CHECK (position >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (animal_id, media_type, position)
);

CREATE UNIQUE INDEX animal_one_main_image_idx
    ON animal_media (animal_id)
    WHERE media_type = 'main_image';
CREATE UNIQUE INDEX animal_one_video_idx
    ON animal_media (animal_id)
    WHERE media_type = 'video';

CREATE INDEX animals_owner_created_idx ON animals (owner_id, created_at DESC);
CREATE INDEX animals_marketplace_idx ON animals (animal_type, city, created_at DESC)
    WHERE status = 'approved';
CREATE INDEX animals_status_created_idx ON animals (status, created_at DESC);
CREATE INDEX animal_media_listing_idx ON animal_media (animal_id, media_type, position);
