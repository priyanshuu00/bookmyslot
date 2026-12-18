const express = require('express');
const bookingController = require('../controllers/bookingController');
const { authenticate, requireAdmin } = require('../middleware/authMiddleware');

const router = express.Router();

router.post('/check-in', authenticate, requireAdmin, bookingController.checkIn);
router.get('/check-ins', authenticate, requireAdmin, bookingController.listCheckIns);

module.exports = router;
