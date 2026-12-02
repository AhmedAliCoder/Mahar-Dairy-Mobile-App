ALTER TABLE animals
    ADD COLUMN IF NOT EXISTS client_operation_id UUID;

CREATE UNIQUE INDEX IF NOT EXISTS animals_owner_client_operation_uq
    ON animals (owner_id, client_operation_id)
    WHERE client_operation_id IS NOT NULL;

ALTER TABLE messages
    ADD COLUMN IF NOT EXISTS client_message_id UUID;

CREATE UNIQUE INDEX IF NOT EXISTS messages_sender_client_message_uq
    ON messages (sender_id, client_message_id)
    WHERE client_message_id IS NOT NULL;
