import { Router } from 'express';
import { asyncRoute, httpError, isUuid } from '../http.js';

function serializeOffer(request, row) {
  const publicUrl = (filePath) => {
    if (!filePath) return '';
    if (/^https?:\/\//i.test(filePath)) return filePath;
    const baseUrl = (process.env.PUBLIC_BASE_URL ||
      `${request.protocol}://${request.get('host')}`).replace(/\/$/, '');
    return `${baseUrl}${filePath}`;
  };
  return {
    id: row.id,
    animalId: row.animal_id,
    sellerId: row.seller_id,
    adminId: row.admin_id,
    askingPrice: Number(row.asking_price),
    status: row.status,
    respondedAt: row.responded_at,
    completedAt: row.completed_at,
    createdAt: row.created_at,
    animal: {
      animalType: row.animal_type,
      breed: row.breed,
      gender: row.gender,
      age: row.age,
      color: row.color,
      weight: row.weight,
      health: row.health,
      calves: row.calves || [],
      vaccinationStatus: row.vaccination_status,
      vaccinationDetails: row.vaccination_details,
      milk: row.milk,
      lactation: row.lactation,
      breedingInfo: row.breeding_info,
      description: row.description,
      city: row.city,
      area: row.area,
      sellerName: row.seller_name || '',
      mainImage: publicUrl(row.main_image),
      extraImages: (row.extra_images || []).map(publicUrl),
    },
  };
}

const offerDetailsQuery = `
  SELECT o.*, a.animal_type, a.breed, a.gender, a.age, a.color, a.weight,
    a.health, a.vaccination_status, a.vaccination_details, a.milk, a.lactation,
    a.breeding_info, a.description, a.city, a.area, a.calves,
    u.full_name AS seller_name,
    COALESCE((
      SELECT m.file_path FROM animal_media m
      WHERE m.animal_id = a.id AND m.media_type = 'main_image'
      LIMIT 1
    ), '') AS main_image,
    COALESCE((
      SELECT array_agg(m.file_path ORDER BY m.position)
      FROM animal_media m
      WHERE m.animal_id = a.id AND m.media_type = 'image'
    ), ARRAY[]::TEXT[]) AS extra_images
  FROM purchase_offers o
  JOIN animals a ON a.id = o.animal_id
  JOIN users u ON u.id = o.seller_id
`;

export function createPurchaseOfferRouter({
  pool,
  authenticate,
  requireRole,
  notificationService,
}) {
  const router = Router();

  router.post('/', authenticate, requireRole('admin'), asyncRoute(async (request, response) => {
    const animalId = request.body?.animalId;
    if (!isUuid(animalId)) throw httpError(400, 'A valid animalId is required.');

    const client = await pool.connect();
    let offer;
    try {
      await client.query('BEGIN');
      const { rows } = await client.query(
        `SELECT id, owner_id, status, sale_type, start_price, fixed_price
         FROM animals WHERE id = $1 FOR UPDATE`,
        [animalId],
      );
      const animal = rows[0];
      if (!animal) throw httpError(404, 'Animal not found.');
      if (animal.status !== 'pending') {
        throw httpError(409, 'Only pending animal submissions can receive a purchase offer.');
      }

      const askingPrice = Number(
        animal.sale_type === 'fixed' ? animal.fixed_price : animal.start_price,
      );
      const inserted = await client.query(
        `INSERT INTO purchase_offers (animal_id, seller_id, admin_id, asking_price)
         VALUES ($1, $2, $3, $4)
         RETURNING *`,
        [animal.id, animal.owner_id, request.auth.sub, askingPrice],
      );
      offer = inserted.rows[0];
      await client.query('COMMIT');
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back purchase offer:', rollbackError);
      });
      if (error.code === '23505') {
        throw httpError(409, 'An active purchase offer already exists for this animal.');
      }
      throw error;
    } finally {
      client.release();
    }

    await notificationService?.notify(offer.seller_id, {
      title: 'Admin purchase offer',
      body: `Admin wants to purchase your animal at your listed asking price of PKR ${Number(offer.asking_price).toLocaleString('en-US')}. Please accept or reject this offer.`,
      type: 'purchase_offer',
      relatedType: 'purchase_offer',
      relatedId: offer.id,
      dedupeKey: `purchase_offer_sent:${offer.id}`,
      required: true,
    });

    const details = await pool.query(`${offerDetailsQuery} WHERE o.id = $1`, [offer.id]);
    return response.status(201).json({ offer: serializeOffer(request, details.rows[0]) });
  }));

  router.get('/:id', authenticate, asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Purchase offer not found.');
    const { rows } = await pool.query(`${offerDetailsQuery} WHERE o.id = $1`, [request.params.id]);
    const offer = rows[0];
    if (
      !offer ||
      (request.auth.role !== 'admin' && offer.seller_id !== request.auth.sub)
    ) {
      throw httpError(404, 'Purchase offer not found.');
    }
    return response.json({ offer: serializeOffer(request, offer) });
  }));

  router.post('/:id/respond', authenticate, asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Purchase offer not found.');
    const action = request.body?.action;
    if (!['accept', 'reject'].includes(action)) {
      throw httpError(400, 'action must be accept or reject.');
    }

    const client = await pool.connect();
    let updatedOffer;
    try {
      await client.query('BEGIN');
      const { rows } = await client.query(
        `SELECT o.*, a.status AS animal_status
         FROM purchase_offers o JOIN animals a ON a.id = o.animal_id
         WHERE o.id = $1
         FOR UPDATE OF a, o`,
        [request.params.id],
      );
      const offer = rows[0];
      if (!offer || offer.seller_id !== request.auth.sub) {
        throw httpError(404, 'Purchase offer not found.');
      }
      if (offer.animal_status !== 'pending') {
        throw httpError(409, 'This animal is no longer pending review.');
      }
      if (offer.status !== 'pending') {
        throw httpError(409, 'This purchase offer is no longer awaiting a response.');
      }
      const result = await client.query(
        `UPDATE purchase_offers SET status = $1, responded_at = NOW(), updated_at = NOW()
         WHERE id = $2 RETURNING *`,
        [action === 'accept' ? 'accepted' : 'rejected', offer.id],
      );
      updatedOffer = result.rows[0];
      await client.query('COMMIT');
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back purchase offer response:', rollbackError);
      });
      throw error;
    } finally {
      client.release();
    }

    await notificationService?.notify(updatedOffer.admin_id, {
      title: action === 'accept' ? 'Purchase offer accepted' : 'Purchase offer rejected',
      body: action === 'accept'
        ? 'The seller accepted your offer. Confirm the purchase to complete the transaction.'
        : 'The seller rejected your purchase offer.',
      type: action === 'accept' ? 'purchase_offer_accepted' : 'purchase_offer_rejected',
      relatedType: 'purchase_offer',
      relatedId: updatedOffer.id,
      dedupeKey: `purchase_offer_response:${updatedOffer.id}`,
      required: true,
    });

    const details = await pool.query(
      `${offerDetailsQuery} WHERE o.id = $1`,
      [updatedOffer.id],
    );
    return response.json({ offer: serializeOffer(request, details.rows[0]) });
  }));

  router.post('/:id/confirm', authenticate, requireRole('admin'), asyncRoute(async (request, response) => {
    if (!isUuid(request.params.id)) throw httpError(404, 'Purchase offer not found.');
    const client = await pool.connect();
    let completed;
    try {
      await client.query('BEGIN');
      const { rows: offerLookup } = await client.query(
        'SELECT animal_id FROM purchase_offers WHERE id = $1',
        [request.params.id],
      );
      if (!offerLookup[0]) throw httpError(404, 'Purchase offer not found.');
      const { rows: animalRows } = await client.query(
        'SELECT status FROM animals WHERE id = $1 FOR UPDATE',
        [offerLookup[0].animal_id],
      );
      const { rows } = await client.query(
        'SELECT * FROM purchase_offers WHERE id = $1 FOR UPDATE',
        [request.params.id],
      );
      const offer = rows[0];
      if (!offer || !animalRows[0]) throw httpError(404, 'Purchase offer not found.');
      if (offer.status !== 'accepted') {
        throw httpError(409, 'The seller must accept the offer before purchase confirmation.');
      }
      if (animalRows[0].status !== 'pending') {
        throw httpError(409, 'This animal is no longer available for purchase.');
      }

      await client.query(
        `INSERT INTO animal_purchases (animal_id, offer_id, seller_id, admin_id, amount)
         VALUES ($1, $2, $3, $4, $5)`,
        [offer.animal_id, offer.id, offer.seller_id, request.auth.sub, offer.asking_price],
      );
      await client.query(
        `UPDATE animals SET status = 'sold', reviewed_at = NOW(),
           reviewed_by = $1, updated_at = NOW()
         WHERE id = $2`,
        [request.auth.sub, offer.animal_id],
      );
      const result = await client.query(
        `UPDATE purchase_offers SET status = 'completed', completed_at = NOW(),
           updated_at = NOW() WHERE id = $1 RETURNING *`,
        [offer.id],
      );
      completed = result.rows[0];
      await client.query('COMMIT');
    } catch (error) {
      await client.query('ROLLBACK').catch((rollbackError) => {
        console.error('Failed to roll back purchase confirmation:', rollbackError);
      });
      if (error.code === '23505') {
        throw httpError(409, 'This animal purchase has already been confirmed.');
      }
      throw error;
    } finally {
      client.release();
    }

    await notificationService?.notify(completed.seller_id, {
      title: 'Admin confirmed the purchase',
      body: 'The Admin confirmed the animal purchase. Payment must be arranged separately.',
      type: 'purchase_completed',
      relatedType: 'purchase_offer',
      relatedId: completed.id,
      dedupeKey: `purchase_completed:${completed.id}`,
      required: true,
    });

    const details = await pool.query(
      `${offerDetailsQuery} WHERE o.id = $1`,
      [completed.id],
    );
    return response.json({ offer: serializeOffer(request, details.rows[0]) });
  }));

  return router;
}
