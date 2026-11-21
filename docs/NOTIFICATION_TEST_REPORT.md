# Notification Test Report

**Inspection date:** 2026-11-20; Workflow B continuation verified live approval
**Overall result:** Backend notification records and foreground Socket.IO delivery
are partially implemented; device push delivery is **BLOCKED**.

## Provider and token registration

The workspace has no configured push provider: no Firebase Messaging dependency,
Android Firebase configuration, push-token table/registration endpoint, or
provider credentials were found. The user had indicated provider configuration
would be added locally, but it is not present in the current workspace.

No push provider was invented or added. Device-token registration, token
persistence, background delivery, OS notification display, and push-tap
navigation therefore remain unverified and must not be reported as working.

## Event coverage

| Event | Existing server behavior | Evidence/status |
|---|---|---|
| New bid | Notifies the seller and current bidder after bid commit. | Implemented through the persisted notification service; not exercised against a live database. |
| Outbid | Notifies the previous bidder when another bidder takes the lead. | Implemented through the persisted notification service; not exercised against a live database. |
| New chat message | Sends `new_message` to joined conversation sockets, `chat_message` to the recipient user room, and a persisted notification. | **Local Socket.IO integration PASS** with two authenticated clients and an isolated mock pool. Real Neon persistence remains blocked. |
| Listing approval/rejection/suspension | Notifies the listing owner after moderation commit. | Live approval API action persisted one unread `animal_approved` notification in Neon. Seller UI receipt and rejection/suspension notifications were not tested. |
| Auction settlement | Notifies the winning buyer and seller; the expired-auction finalizer notifies the same parties. | Existing server tests cover the mocked finalizer and settlement flows. No live order/notification rows were created. |
| Demo payment | Notifies buyer and seller on success, buyer on failure, and both parties when COD is collected. | Existing server tests cover mocked demo-payment flows. No live payment or notification rows were created. |

`createNotificationService` writes the notification row first and emits the
serialized `notification` event to a connected user room only after a row is
returned. The canonical server now attaches its existing Socket.IO hub and
passes it to the notification service. Socket delivery is foreground
realtime—not FCM or background push. The current Flutter client listens for
incoming chat messages in the chat screen; it does not subscribe globally to
the generic `notification` socket event.

## Read/unread and tap behavior

- Authenticated REST endpoints list notifications and return unread counts.
- Read-one, read-all, and delete operations are scoped to the authenticated
  user.
- The notification screen routes existing related entity types to animal,
  conversation, order, payment, and purchase-offer screens.
- These are REST/in-app behaviors. No physical push tap or device badge test
  was possible.

## Verification run

- Backend regression suite: **138 passed, 0 failed** in the prior full run.
- Workflow B focused auction/bid/settlement regression: **22 passed, 0 failed**.
- Focused local realtime integration: **4 passed, 0 failed**. It verifies
  participant delivery without a refresh, notification event delivery,
  history retrieval, hidden-conversation denial, missing/revoked JWT rejection,
  and socket disconnection on logout. Its pool is a test double; it is not a
  Neon write test.
- Existing notification REST tests exercise authentication, list/unread,
  read-one, read-all, and delete contracts with a mock pool.
- The live listing-approval notification was confirmed in Neon as unread. No
  seller session was available to verify REST/socket receipt.
- No Android device was connected. No provider token or push message was sent.

## Remaining blockers

1. Add the configured provider's local client/platform files and server
   settings without sharing credentials in chat.
2. Implement and test device-token registration, rotation, invalid-token
   cleanup, recipient selection, and push send failures against the selected
   provider.
3. Add a client handler for foreground notification events and verify tap
   routing and unread counts on a physical Android device.
4. Repeat event delivery and persistence checks with disposable seller,
   buyer, and admin accounts on a disposable Neon branch.

**Conclusion:** Persisted notification records and the locally tested
foreground chat socket are not evidence of push delivery. Push and physical
device notification acceptance remain blocked.
