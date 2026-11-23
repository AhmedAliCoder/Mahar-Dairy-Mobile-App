# Neon Migration Reconciliation

**Inspection date:** 2026-11-21
**Database access:** schema/history inspections used read-only transactions; no migrations or schema changes were applied.

## Result

The configured Neon target's current schema and migration history were queried
in read-only transactions. After the development startup policy changed,
`npm run dev` was run successfully and skipped migrations. Existing demo
accounts were verified read-only and no expired auctions were present. No
migration or schema change was applied.

The migration histories are not interchangeable. The explicit migration
runner will try every local filename not present in `schema_migrations`; it
checks filenames and checksums, not whether an equivalent migration was
deployed under another name. Do not run `npm run migrate` against this target
until the lineage is reconciled. Development startup skips automatic migration
by default to prevent the duplicate-column startup failure.

The runner now has a narrowly scoped `npm run migrate:reserved-status` command
for the guarded `012_reserved_animal_status.sql` migration only. It requires
existing migration history and cannot target any other migration. This does
not reconcile or mark local 010/011 as applied; the ordinary `npm run migrate`
will remain blocked until that lineage is reconciled. Run the targeted command
only after read-only preflight confirms the constraint is the expected
seven-status definition and the database owner approves the schema change.

## Migration history comparison

| Database history | Local checkout | Finding |
|---|---|---|
| `001_initial_schema.sql` | Same filename and SHA-256 | Match |
| `002_animals.sql` | Same filename and SHA-256 | Match |
| `003_bids.sql` | Same filename and SHA-256 | Match |
| `004_legacy_schema_compatibility.sql` | Same filename and SHA-256 | Match |
| `005_notifications_and_messaging.sql` | Same filename and SHA-256 | Match |
| `006_orders.sql` | Same filename and SHA-256 | Match |
| `007_animal_calves.sql` | Same filename and SHA-256 | Match |
| `008_purchase_offers.sql` | Same filename and SHA-256 | Match |
| `009_animal_price_predictions.sql` | No local file with this name | Deployed-only history entry |
| `009_revoked_access_tokens.sql` | Same filename and SHA-256 | Match |
| `010_demo_payments.sql` | Local has `011_demo_payments.sql`, a different name/checksum | Deployed-only filename; the `payments` table already exists |
| `011_animal_health_predictions.sql` | No local file with this name | Deployed-only history entry |
| — | `010_animal_ai_predictions.sql` | Local-only pending filename; AI columns and its status constraint already exist in Neon |
| — | `011_demo_payments.sql` | Local-only pending filename; would try to create the existing `payments` table |

The shared migration checksums through `009_revoked_access_tokens.sql` match.
The deployment records separate price and health prediction migrations,
whereas this checkout has a combined AI migration. The exact deployed SQL
source for the three deployed-only filenames was not available locally, so
their checksums cannot establish equivalence to the checkout's migrations.

If the current runner is invoked on this target, the first unmatched local
migration is `010_animal_ai_predictions.sql`. Its `ALTER TABLE` adds AI
columns that are already present, so it is expected to fail and roll back
before the reserved-status check becomes effective. If that entry were
manually bypassed, local `011_demo_payments.sql` is also unmatched and tries
to create the existing `payments` table. Neither migration was run.

## Live schema comparison

The read-only catalog inspection found these public application tables:
`users`, `animals`, `animal_media`, `bids`, `notifications`, `conversations`,
`messages`, `orders`, `payments`, `purchase_offers`, `animal_purchases`,
`email_codes`, `revoked_access_tokens`, and `schema_migrations`.

- `animals` has the AI estimate/model/timestamp and predicted-health columns
  used by the current model flow. It also retains legacy
  `main_image`/`extra_images`/`video_url` columns alongside `animal_media`;
  the old columns must not be dropped without a separate data and application
  compatibility review.
- `animals.bid_increment` is absent, consistent with the checkout migration
  that removes it.
- The deployed `animals_status_check` permits `draft`, `pending`, `approved`,
  `rejected`, `suspended`, `sold`, and `closed`; it excludes `reserved`.
  The only animal row observed was `closed`; no `active` or `reserved` rows
  were present.
- Order, payment, bid, message, notification, purchase-offer, and media checks
  and foreign keys were present in the catalog. The previous audit's
  read-only relationship checks found no orphan rows in the inspected tables.
- There are no user-defined triggers in `public`. The public functions
  inspected were PostgreSQL `pgcrypto` functions; no application-defined
  functions were found.
- Several older/redundant indexes remain. In particular, both
  `users_email_uq` and `users_email_lower_unique` index `lower(email)`, and
  both username counterparts index `lower(username)`. Animal/media and bid
  indexes also include prefix/overlapping definitions. Do not remove indexes
  as part of the status fix; confirm query use and ownership separately.
- Legacy and current checks overlap on price columns (for example
  non-negative and positive checks). These are not blockers to the current
  request and were not altered.

## Animal lifecycle and business meaning

`reserved` is a valid business state in the current workflow: a buyer's
pending order or payment reserves an approved listing; successful payment
transitions it to `sold`; cancelling/returning the order restores a fixed
listing to `approved` or closes an auction. The order and payment paths already
write `reserved`, and settlement writes `sold`.

The remaining state behavior is:

| Status | Meaning and transition evidence |
|---|---|
| `draft` | Unpublished seller-owned listing; the owner may submit eligible drafts. |
| `pending` | Waiting for moderation. |
| `approved` | Marketplace-visible and eligible for bid/purchase. |
| `active` | Legacy-only value; migration `004_legacy_schema_compatibility.sql` converts it to `approved`. No current canonical route writes it. |
| `reserved` | Pending order/payment; required by checkout and settlement. Missing from deployed check constraint. |
| `sold` | Successful paid sale or completed supported purchase. |
| `rejected` | Moderation rejection; owner may resubmit under the existing route rules. |
| `suspended` | Admin moderation state; not marketplace-visible. |
| `closed` | Ended auction without a sale or a cancelled/returned auction. |

The checkout code was tightened to check affected rows when reserving and
selling an animal, roll back a payment/order if the animal cannot become
`sold`, and reject moderation of a `reserved` listing. Focused tests cover
those protections. These changes do not alter the database.

The PostgreSQL `23514` raised when finalizing an auction or creating its
pending order is consistent with the deployed constraint excluding
`reserved`. The write is intentional: a valid winning bid creates a pending
order and reserves the animal; payment later changes it to `sold`. An auction
with no valid bid is instead marked `closed`. Do not replace these application
transitions with `sold` or `closed` to work around the constraint.

Migration `012_reserved_animal_status.sql` is the forward schema fix. It
changes only `animals_status_check`, validates the replacement constraint, and
does not rewrite animal/order data. The targeted `npm run migrate:reserved-status`
command can apply only this independently guarded migration after the preflight
and approval above. It deliberately does not resolve the other history drift.
The ordinary `npm run migrate` remains **unsafe on the currently reconciled
target**: local 010 attempts to add AI columns already present, and local 011
attempts to create the existing payments table. Reconcile those migration-
history entries before running the full migration set. Do not mark migrations
applied manually or run a migration against the shared target without
preflight and database-owner approval.

## Candidate forward migration (not executed)

After the owner approves a disposable branch and migration history has been
reconciled or the targeted command's preflight is complete, the status change
can be delivered by `server/db/migrations/012_reserved_animal_status.sql`.
Preflight must confirm the existing constraint definition and that no status
outside the allow-list below is present. The transaction below replaces only
the check constraint, never a table or application data:

```sql
BEGIN;
LOCK TABLE public.animals IN SHARE ROW EXCLUSIVE MODE;

DO $$
DECLARE
    current_definition TEXT;
BEGIN
    SELECT pg_get_constraintdef(oid, true)
      INTO current_definition
      FROM pg_constraint
     WHERE conrelid = 'public.animals'::regclass
       AND conname = 'animals_status_check'
       AND contype = 'c';

    IF current_definition IS DISTINCT FROM
       'CHECK (status = ANY (ARRAY[''draft''::text, ''pending''::text, ''approved''::text, ''rejected''::text, ''suspended''::text, ''sold''::text, ''closed''::text]))'
    THEN
        RAISE EXCEPTION 'Unexpected animals_status_check definition; aborting';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.animals
         WHERE status NOT IN (
             'draft', 'pending', 'approved', 'rejected',
             'suspended', 'reserved', 'sold', 'closed'
         )
    ) THEN
        RAISE EXCEPTION 'Unexpected animal status found; aborting';
    END IF;
END
$$;

ALTER TABLE public.animals
    ADD CONSTRAINT animals_status_check_v2
    CHECK (status IN (
        'draft', 'pending', 'approved', 'rejected',
        'suspended', 'reserved', 'sold', 'closed'
    )) NOT VALID;
ALTER TABLE public.animals DROP CONSTRAINT animals_status_check;
ALTER TABLE public.animals
    RENAME CONSTRAINT animals_status_check_v2 TO animals_status_check;
ALTER TABLE public.animals VALIDATE CONSTRAINT animals_status_check;

COMMIT;
```

This SQL is a reviewed candidate, not an authorization to run it. Before
application, verify it on a disposable branch with the exact reconciled
baseline and obtain explicit database-owner approval. Any unexpected
constraint definition or status must stop the migration.

## Required reconciliation and approval

1. Obtain the exact deployed SQL/checksum sources for
   `009_animal_price_predictions.sql`, `010_demo_payments.sql`, and
   `011_animal_health_predictions.sql`.
2. Compare their effects to the live columns, constraints, indexes, and
   payment table. Establish a canonical migration sequence without fabricating
   history or marking files applied solely because objects appear to exist.
3. Test the reconciliation and candidate status change on a disposable Neon
   branch. Re-run catalog, foreign-key, and status checks there.
4. Request explicit authorization before any schema change on a shared or
   production Neon target. No such change has been performed.
