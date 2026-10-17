# Legacy backend (deprecated)

Do not install or run this directory. The maintained API and database setup are
in [`../server/`](../server/), documented in [`../README.md`](../README.md).

The old implementation contains animal/media, bidding, cart/checkout, order,
chat/messages, notifications, complaint, and admin moderation/statistics routes.
Its schema also contains the supporting marketplace tables. These are a
migration inventory, not endpoints available from the canonical API. The old
API has an optional anonymous mode that trusts client-supplied ownership data,
and its schema contains conflicting appended SQL; do not expose it.

Marketplace functionality will be migrated incrementally into `server/` with
the canonical authentication contract and tested before the legacy tree is
removed.
