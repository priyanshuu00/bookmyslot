const express = require('express');
const slotController = require('../controllers/slotController');
const { authenticate, requireAdmin } = require('../middleware/authMiddleware');

const router = express.Router();

router.get('/', authenticate, slotController.listSlots);
router.post('/', authenticate, requireAdmin, slotController.createSlot);
router.patch('/:id', authenticate, requireAdmin, slotController.updateSlot);
router.delete('/:id', authenticate, requireAdmin, slotController.deleteSlot);

module.exports = router;
