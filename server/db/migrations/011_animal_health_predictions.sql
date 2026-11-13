ALTER TABLE animals
    ADD COLUMN ai_predicted_health TEXT,
    ADD COLUMN ai_health_confidence NUMERIC(6, 5)
        CHECK (
            ai_health_confidence IS NULL OR
            (ai_health_confidence >= 0 AND ai_health_confidence <= 1)
        ),
    ADD COLUMN ai_health_model_version TEXT,
    ADD COLUMN ai_health_prediction_date TIMESTAMPTZ,
    ADD CONSTRAINT animals_ai_health_prediction_metadata_check CHECK (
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
    );
