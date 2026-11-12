ALTER TABLE animals
    ADD COLUMN ai_predicted_price NUMERIC(14, 2)
        CHECK (ai_predicted_price IS NULL OR ai_predicted_price > 0),
    ADD COLUMN ai_model_version TEXT,
    ADD COLUMN ai_prediction_date TIMESTAMPTZ,
    ADD CONSTRAINT animals_ai_prediction_metadata_check CHECK (
        (ai_predicted_price IS NULL AND ai_model_version IS NULL AND ai_prediction_date IS NULL)
        OR
        (ai_predicted_price IS NOT NULL AND ai_model_version IS NOT NULL AND ai_prediction_date IS NOT NULL)
    );
