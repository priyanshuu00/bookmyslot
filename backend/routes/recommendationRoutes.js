const express = require('express');
const recommendationController = require('../controllers/recommendationController');
const { authenticate } = require('../middleware/authMiddleware');

const router = express.Router();

router.get('/slots', authenticate, recommendationController.getRecommendedSlots);

module.exports = router;
