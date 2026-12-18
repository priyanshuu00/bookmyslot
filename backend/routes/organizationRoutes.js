const express = require('express');
const organizationController = require('../controllers/organizationController');
const { authenticate, requireAdmin, requireOrganization } = require('../middleware/authMiddleware');

const router = express.Router();

router.post('/', authenticate, organizationController.createOrganization);
router.get('/me', authenticate, requireAdmin, organizationController.getMyOrganization);
router.patch('/me', authenticate, requireAdmin, requireOrganization, organizationController.updateMyOrganization);
router.get('/', authenticate, organizationController.listOrganizations);
router.get('/:id', authenticate, organizationController.getOrganization);

module.exports = router;
