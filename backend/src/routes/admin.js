const router = require('express').Router();
const pool = require('../db');
const { requireAdmin } = require('../middleware/auth');
const { asyncHandler } = require('../utils/helpers');

const rate = () => {
  const n = Number(process.env.COMMISSION_RATE || 0.05);
  return Number.isFinite(n) && n >= 0 ? n : 0.05;
};

// GET /api/admin/stats
router.get('/stats', requireAdmin, asyncHandler(async (_req, res) => {
  const commissionRate = rate();
  const [users, animals, bids, orders, complaints, gmv] = await Promise.all([
    pool.query(`SELECT role, COUNT(*)::int AS n FROM users GROUP BY role`),
    pool.query(`SELECT status, COUNT(*)::int AS n FROM animals GROUP BY status`),
    pool.query(`SELECT COUNT(*)::int AS n FROM bids`),
    pool.query(`SELECT status, COUNT(*)::int AS n, COALESCE(SUM(amount),0)::float AS total FROM orders GROUP BY status`),
    pool.query(`SELECT status, COUNT(*)::int AS n FROM complaints GROUP BY status`),
    pool.query(`SELECT COALESCE(SUM(amount),0)::float AS total FROM orders WHERE status IN ('paid','shipped','completed')`),
  ]);

  const toMap = (rows, key = 'status') =>
    Object.fromEntries(rows.map((r) => [r[key] || r.role, r.n]));

  const gmvTotal = Number(gmv.rows[0].total || 0);
  res.json({
    users: toMap(users.rows, 'role'),
    animals: toMap(animals.rows),
    bids: bids.rows[0].n,
    orders: Object.fromEntries(orders.rows.map((r) => [r.status, { count: r.n, total: Number(r.total) }])),
    complaints: toMap(complaints.rows),
    market: {
      gmv: gmvTotal,
      commissionRate,
      estimatedCommission: Math.round(gmvTotal * commissionRate * 100) / 100,
    },
  });
}));

// ==========================================
// NEW ADMIN ROUTES ADDED HERE
// ==========================================

// GET /api/admin/pending-animals
router.get('/pending-animals', requireAdmin, asyncHandler(async (req, res) => {
    const query = `
        SELECT a.*, u.full_name as seller_name, u.phone_number
        FROM animals a
        JOIN users u ON a.seller_id = u.id
        WHERE a.status = 'pending_approval'
        ORDER BY a.created_at ASC;
    `;
    const { rows } = await pool.query(query);
    res.status(200).json({ success: true, data: rows });
}));

// PUT /api/admin/animals/:id/status
router.put('/animals/:id/status', requireAdmin, asyncHandler(async (req, res) => {
    const animalId = req.params.id;
    const { status } = req.body; 

    const query = `
        UPDATE animals 
        SET status = $1 
        WHERE id = $2 
        RETURNING *;
    `;
    const { rows } = await pool.query(query, [status, animalId]);
    
    if (rows.length === 0) {
        return res.status(404).json({ success: false, message: 'Animal not found' });
    }

    res.status(200).json({ 
        success: true, 
        message: `Animal status updated to ${status}`,
        data: rows[0]
    });
}));

module.exports = router;