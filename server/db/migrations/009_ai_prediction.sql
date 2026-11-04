ALTER TABLE animals
    ADD COLUMN IF NOT EXISTS ai_price NUMERIC(14, 2),
    ADD COLUMN IF NOT EXISTS ai_health TEXT NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS ai_prediction_status TEXT NOT NULL DEFAULT 'pending';

ALTER TABLE animals
    DROP CONSTRAINT IF EXISTS animals_ai_prediction_status_check;

ALTER TABLE animals
    ADD CONSTRAINT animals_ai_prediction_status_check CHECK (
        ai_prediction_status IN ('pending', 'ready', 'unavailable')
    );
