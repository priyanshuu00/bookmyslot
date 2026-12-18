const express = require('express');
const slotController = require('../controllers/slotController');
const { authenticate, requireAdmin, requireOrganization } = require('../middleware/authMiddleware');

const router = express.Router();

router.get('/', authenticate, slotController.listSlots);
router.post('/', authenticate, requireAdmin, requireOrganization, slotController.createSlot);
router.patch('/:id', authenticate, requireAdmin, requireOrganization, slotController.updateSlot);
router.delete('/:id', authenticate, requireAdmin, requireOrganization, slotController.deleteSlot);

module.exports = router;
