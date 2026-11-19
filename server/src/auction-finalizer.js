const defaultBatchSize = 25;

export async function finalizeExpiredAuctions({
  pool,
  notificationService,
  batchSize = defaultBatchSize,
}) {
  const client = await pool.connect();
  const notifications = [];
  let sold = 0;
  let unsold = 0;

  try {
    await client.query('BEGIN');
    const { rows: animals } = await client.query(
      `SELECT * FROM animals
       WHERE sale_type = 'auction'
         AND status = 'approved'
         AND auction_end_at <= NOW()
       ORDER BY auction_end_at ASC
       LIMIT $1
       FOR UPDATE SKIP LOCKED`,
      [batchSize],
    );

    for (const animal of animals) {
      const existingOrder = await client.query(
        `SELECT status FROM orders
         WHERE animal_id = $1 AND status NOT IN ('cancelled', 'returned')
         LIMIT 1`,
        [animal.id],
      );
      if (existingOrder.rows[0]) {
        await client.query(
          `UPDATE animals SET status = $1, updated_at = NOW()
           WHERE id = $2 AND status = 'approved'`,
          [
            ['paid', 'completed'].includes(existingOrder.rows[0].status)
              ? 'sold'
              : 'reserved',
            animal.id,
          ],
        );
        continue;
      }

      const { rows: bids } = await client.query(
        `SELECT id, bidder_id, amount FROM bids
         WHERE animal_id = $1
           AND bidder_id <> $2
           AND amount >= $3
         ORDER BY amount DESC, created_at ASC
         LIMIT 1`,
        [animal.id, animal.owner_id, Number(animal.start_price)],
      );
      const topBid = bids[0];

      if (!topBid) {
        await client.query(
          `UPDATE animals SET status = 'closed', updated_at = NOW()
           WHERE id = $1 AND status = 'approved'`,
          [animal.id],
        );
        notifications.push({
          userId: animal.owner_id,
          title: 'Auction ended without bids',
          body: `Your ${animal.animal_type} (${animal.breed}) auction ended without a valid bid. The listing is marked unsold and can be managed for relisting.`,
          type: 'auction',
          relatedType: 'animal',
          relatedId: animal.id,
          dedupeKey: `auction_unsold:${animal.id}`,
        });
        unsold += 1;
        continue;
      }

      const { rows: orders } = await client.query(
        `INSERT INTO orders
           (animal_id, buyer_id, seller_id, amount, status, payment_method)
         VALUES ($1, $2, $3, $4, 'pending', 'cod')
         RETURNING id`,
        [animal.id, topBid.bidder_id, animal.owner_id, Number(topBid.amount)],
      );
      const order = orders[0];
      await client.query(
        `UPDATE animals SET status = 'reserved', updated_at = NOW()
         WHERE id = $1 AND status = 'approved'`,
        [animal.id],
      );
      notifications.push(
        {
          userId: topBid.bidder_id,
          title: 'Auction won - payment pending',
          body: `You are the winning bidder for ${animal.animal_type} (${animal.breed}) at PKR ${Number(topBid.amount).toLocaleString('en-US')}. Complete demo payment from your purchases.`,
          type: 'auction',
          relatedType: 'order',
          relatedId: order.id,
          dedupeKey: `auction_winner_buyer:${order.id}`,
        },
        {
          userId: animal.owner_id,
          title: 'Winning bidder identified',
          body: `Your ${animal.animal_type} (${animal.breed}) auction has a winning bid of PKR ${Number(topBid.amount).toLocaleString('en-US')}. Payment is pending.`,
          type: 'auction',
          relatedType: 'order',
          relatedId: order.id,
          dedupeKey: `auction_winner_seller:${order.id}`,
        },
      );
      sold += 1;
    }

    await client.query('COMMIT');
  } catch (error) {
    await client.query('ROLLBACK').catch((rollbackError) => {
      console.error('Failed to roll back expired auction finalization:', rollbackError);
    });
    throw error;
  } finally {
    client.release();
  }

  for (const notification of notifications) {
    await notificationService?.notify(notification.userId, notification);
  }
  return { processed: sold + unsold, sold, unsold };
}

export function startAuctionFinalizer({
  pool,
  notificationService,
  intervalMs = 30_000,
  batchSize = defaultBatchSize,
}) {
  let running = false;
  const run = async () => {
    if (running) return;
    running = true;
    try {
      await finalizeExpiredAuctions({ pool, notificationService, batchSize });
    } catch (error) {
      console.error('Expired auction finalization failed:', error);
    } finally {
      running = false;
    }
  };

  const timer = setInterval(run, intervalMs);
  timer.unref?.();
  void run();
  return () => clearInterval(timer);
}
