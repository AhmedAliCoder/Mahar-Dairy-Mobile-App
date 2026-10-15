const pool = require('../db'); 

// 1. Pending animals get karne ka function
exports.getPendingAnimals = async (req, res) => {
    try {
        const query = `
            SELECT a.*, u.full_name as seller_name, u.phone_number
            FROM animals a
            JOIN users u ON a.seller_id = u.id
            WHERE a.status = 'pending_approval'
            ORDER BY a.created_at ASC;
        `;
        const { rows } = await pool.query(query);
        res.status(200).json({ success: true, data: rows });
    } catch (error) {
        res.status(500).json({ success: false, message: 'Server Error' });
    }
};

// 2. Animal ka status update (Approve/Reject) karne ka function
exports.updateAnimalStatus = async (req, res) => {
    const animalId = req.params.id;
    const { status } = req.body; // 'available' ya 'rejected' pass karenge Flutter se

    try {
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
    } catch (error) {
        res.status(500).json({ success: false, message: 'Error updating status' });
    }
};