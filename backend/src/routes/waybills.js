const express = require('express');
const { Pool } = require('pg');
const authMiddleware = require('../middleware/auth');

const router = express.Router();
const db = new Pool({ connectionString: process.env.DATABASE_URL });

router.use(authMiddleware);

// GET /waybills
router.get('/', async (req, res) => {
  try {
    const { page = 1, limit = 20 } = req.query;
    const offset = (page - 1) * limit;
    const result = await db.query(
      'SELECT * FROM waybills WHERE user_id = $1 ORDER BY created_at DESC LIMIT $2 OFFSET $3',
      [req.userId, limit, offset]
    );
    res.json({ data: result.rows, total: result.rowCount });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// GET /waybills/:id
router.get('/:id', async (req, res) => {
  try {
    const result = await db.query('SELECT * FROM waybills WHERE id = $1 AND user_id = $2', [req.params.id, req.userId]);
    if (result.rows.length === 0) return res.status(404).json({ error: 'Not found' });
    res.json({ data: result.rows[0] });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// POST /waybills
router.post('/', async (req, res) => {
  try {
    const { title, status, paper_data, electronic_data, fixed_data, mismatches, image_url, document_type } = req.body;
    const result = await db.query(
      `INSERT INTO waybills (user_id, title, status, paper_data, electronic_data, fixed_data, mismatches, image_url, document_type)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) RETURNING *`,
      [req.userId, title || 'Untitled', status || 'draft',
       JSON.stringify(paper_data), JSON.stringify(electronic_data),
       JSON.stringify(fixed_data), JSON.stringify(mismatches || []),
       image_url, document_type]
    );
    res.status(201).json({ data: result.rows[0] });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// PUT /waybills/:id
router.put('/:id', async (req, res) => {
  try {
    const { title, status, paper_data, electronic_data, fixed_data, mismatches } = req.body;
    const result = await db.query(
      `UPDATE waybills SET title=$1, status=$2, paper_data=$3, electronic_data=$4,
       fixed_data=$5, mismatches=$6, updated_at=NOW()
       WHERE id=$7 AND user_id=$8 RETURNING *`,
      [title, status, JSON.stringify(paper_data), JSON.stringify(electronic_data),
       JSON.stringify(fixed_data), JSON.stringify(mismatches || []), req.params.id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Not found' });
    res.json({ data: result.rows[0] });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// DELETE /waybills/:id
router.delete('/:id', async (req, res) => {
  try {
    await db.query('DELETE FROM waybills WHERE id = $1 AND user_id = $2', [req.params.id, req.userId]);
    res.json({ success: true });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

module.exports = router;
