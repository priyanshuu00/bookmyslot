const jwt = require('jsonwebtoken');
const prisma = require('../db');

exports.authenticate = (req, res, next) => {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) {
    return res.status(401).json({ message: 'Authentication token missing' });
  }

  const token = header.slice(7);
  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    req.user = { userId: decoded.userId, role: decoded.role };
    next();
  } catch (err) {
    return res.status(401).json({ message: 'Invalid or expired token' });
  }
};

exports.requireAdmin = (req, res, next) => {
  if (!req.user || req.user.role !== 'ADMIN') {
    return res.status(403).json({ message: 'Admin access required' });
  }
  next();
};

exports.requireOrganization = async (req, res, next) => {
  try {
    const organization = await prisma.organization.findUnique({
      where: { ownerId: req.user.userId },
    });
    if (!organization) {
      return res.status(403).json({ message: 'Please create your organization profile first' });
    }
    req.organization = organization;
    next();
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};
