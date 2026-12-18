const express = require('express');
const bookingController = require('../controllers/bookingController');
const adminAnalyticsController = require('../controllers/adminAnalyticsController');
const { authenticate, requireAdmin } = require('../middleware/authMiddleware');

const router = express.Router();

router.post('/check-in', authenticate, requireAdmin, bookingController.checkIn);
router.get('/check-ins', authenticate, requireAdmin, bookingController.listCheckIns);
router.patch('/bookings/:id/status', authenticate, requireAdmin, adminAnalyticsController.updateBookingStatus);
router.get('/analytics', authenticate, requireAdmin, adminAnalyticsController.analytics);
router.get('/no-shows', authenticate, requireAdmin, adminAnalyticsController.noShows);
router.get('/customers/:id/history', authenticate, requireAdmin, adminAnalyticsController.customerHistory);

module.exports = router;
