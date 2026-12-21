const express = require('express');
const bookingController = require('../controllers/bookingController');
const { authenticate, requireAdmin, requireOrganization } = require('../middleware/authMiddleware');

const router = express.Router();

router.get('/my', authenticate, bookingController.myBookings);
router.get('/', authenticate, requireAdmin, requireOrganization, bookingController.listBookings);
router.post('/', authenticate, bookingController.createBooking);
router.patch('/:id/cancel', authenticate, bookingController.cancelBooking);
router.patch('/:id/reschedule', authenticate, bookingController.rescheduleBooking);
router.get('/:id/qr', authenticate, bookingController.getBookingQr);
router.get('/:id/meeting', authenticate, bookingController.getBookingMeeting);
router.post('/:id/join', authenticate, bookingController.joinBookingMeeting);

module.exports = router;
