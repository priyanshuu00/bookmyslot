const express = require('express');
const bookingController = require('../controllers/bookingController');
const adminAnalyticsController = require('../controllers/adminAnalyticsController');
const { authenticate, requireAdmin, requireOrganization } = require('../middleware/authMiddleware');

const router = express.Router();

router.post('/check-in', authenticate, requireAdmin, requireOrganization, bookingController.checkIn);
router.get('/check-ins', authenticate, requireAdmin, requireOrganization, bookingController.listCheckIns);
router.patch('/bookings/:id/status', authenticate, requireAdmin, requireOrganization, adminAnalyticsController.updateBookingStatus);
router.get('/analytics', authenticate, requireAdmin, requireOrganization, adminAnalyticsController.analytics);
router.get('/no-shows', authenticate, requireAdmin, requireOrganization, adminAnalyticsController.noShows);
router.get('/customers/:id/history', authenticate, requireAdmin, requireOrganization, adminAnalyticsController.customerHistory);

module.exports = router;
