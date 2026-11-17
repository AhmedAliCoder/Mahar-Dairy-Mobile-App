CREATE TABLE revoked_access_tokens (
    token_hash CHAR(64) PRIMARY KEY,
    expires_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX revoked_access_tokens_expires_at_idx
    ON revoked_access_tokens (expires_at);
