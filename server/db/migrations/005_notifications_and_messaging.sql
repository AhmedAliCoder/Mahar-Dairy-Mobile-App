CREATE TABLE notifications (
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

CREATE INDEX notifications_user_created_idx
    ON notifications (user_id, created_at DESC);
CREATE INDEX notifications_user_unread_idx
    ON notifications (user_id, created_at DESC)
    WHERE is_read = FALSE;
CREATE UNIQUE INDEX notifications_user_dedupe_uq
    ON notifications (user_id, dedupe_key)
    WHERE dedupe_key IS NOT NULL;

CREATE TABLE conversations (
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

CREATE UNIQUE INDEX conversations_pair_context_uq
    ON conversations (
        LEAST(user_a, user_b),
        GREATEST(user_a, user_b),
        COALESCE(animal_id, '00000000-0000-0000-0000-000000000000')
    );
CREATE INDEX conversations_user_a_updated_idx
    ON conversations (user_a, updated_at DESC);
CREATE INDEX conversations_user_b_updated_idx
    ON conversations (user_b, updated_at DESC);

CREATE TABLE messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    sender_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    body TEXT NOT NULL CHECK (char_length(body) BETWEEN 1 AND 2000),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    read_at TIMESTAMPTZ
);

CREATE INDEX messages_conversation_created_idx
    ON messages (conversation_id, created_at DESC);
CREATE INDEX messages_conversation_unread_idx
    ON messages (conversation_id, sender_id)
    WHERE read_at IS NULL;
