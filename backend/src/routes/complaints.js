const router = require('express').Router();
const pool = require('../db');
const { requireAuth, requireAdmin } = require('../middleware/auth');
const { HttpError, asyncHandler, str, isUuid } = require('../utils/helpers');

function toComplaint(r) {
  return {
    id: r.id,
    reporterId: r.reporter_id,
    againstUserId: r.against_user_id,
    animalId: r.animal_id,
    subject: r.subject,
    body: r.body,
    status: r.status,
    adminNote: r.admin_note,
    createdAt: r.created_at,
  };
}

router.get('/', requireAuth, asyncHandler(async (req, res) => {
  const admin = req.user.role === 'admin';
  const sql = admin
    ? 'SELECT * FROM complaints ORDER BY created_at DESC LIMIT 200'
    : 'SELECT * FROM complaints WHERE reporter_id = $1 ORDER BY created_at DESC LIMIT 200';
  const { rows } = await pool.query(sql, admin ? [] : [req.user.id]);
  res.json({ complaints: rows.map(toComplaint) });
}));

router.post('/', requireAuth, asyncHandler(async (req, res) => {
  const subject = str(req.body.subject);
  if (!subject) throw new HttpError(400, 'subject is required.');
  const against = str(req.body.againstUserId);
  const animalId = str(req.body.animalId);
  const { rows } = await pool.query(
    `INSERT INTO complaints (reporter_id, against_user_id, animal_id, subject, body)
     VALUES ($1,$2,$3,$4,$5) RETURNING *`,
    [
      req.user.id,
      isUuid(against) ? against : null,
      isUuid(animalId) ? animalId : null,
      subject,
      str(req.body.body),
    ]
  );
  res.status(201).json({ message: 'Complaint submitted', complaint: toComplaint(rows[0]) });
}));

router.put('/:id', requireAdmin, asyncHandler(async (req, res) => {
  if (!isUuid(req.params.id)) throw new HttpError(404, 'Complaint not found');
  const status = str(req.body.status).toLowerCase();
  if (status && !['open', 'reviewing', 'resolved', 'dismissed'].includes(status)) {
    throw new HttpError(400, 'Invalid complaint status.');
  }
  const { rows } = await pool.query(
    `UPDATE complaints
        SET status = COALESCE(NULLIF($1, ''), status),
            admin_note = COALESCE($2, admin_note),
            updated_at = now()
      WHERE id = $3 RETURNING *`,
    [status, req.body.adminNote !== undefined ? str(req.body.adminNote) : null, req.params.id]
  );
  if (!rows.length) throw new HttpError(404, 'Complaint not found');
  res.json({ message: 'Complaint updated', complaint: toComplaint(rows[0]) });
}));

module.exports = router;
