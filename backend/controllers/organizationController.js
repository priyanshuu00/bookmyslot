const jwt = require('jsonwebtoken');
const { z } = require('zod');
const prisma = require('../db');

const CATEGORIES = ['CLINIC', 'SALON', 'CONSULTING', 'FITNESS', 'EDUCATION', 'OTHER'];

const createOrganizationSchema = z.object({
  name: z.string().trim().min(2),
  category: z.enum(CATEGORIES),
  description: z.string().trim().optional(),
  city: z.string().trim().min(1),
  address: z.string().trim().min(1),
  phone: z.string().trim().optional(),
});

const updateOrganizationSchema = createOrganizationSchema.partial();

const listQuerySchema = z.object({
  q: z.string().trim().optional(),
  category: z.enum(CATEGORIES).optional(),
  city: z.string().trim().optional(),
});

const publicUser = { id: true, name: true, email: true, role: true, createdAt: true };

const todayDate = () => new Date(`${new Date().toISOString().slice(0, 10)}T00:00:00.000Z`);

const availableSlotsCount = () => ({
  select: { slots: { where: { status: 'AVAILABLE', date: { gte: todayDate() } } } },
});

const withAvailableSlotsCount = (organization) => {
  const { _count, ...rest } = organization;
  return { ...rest, availableSlotsCount: _count.slots };
};

const validationError = (res, parsed) =>
  res.status(400).json({
    message: 'Validation failed',
    errors: parsed.error.issues.map((issue) => ({
      path: issue.path.join('.'),
      message: issue.message,
    })),
  });

const signFreshToken = (user) =>
  jwt.sign({ userId: user.id, role: user.role }, process.env.JWT_SECRET, { expiresIn: '7d' });

exports.createOrganization = async (req, res) => {
  const parsed = createOrganizationSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  try {
    const existing = await prisma.organization.findUnique({
      where: { ownerId: req.user.userId },
    });
    if (existing) {
      return res.status(409).json({ message: 'You already own an organization' });
    }

    const { organization, user } = await prisma.$transaction(async (tx) => {
      const organization = await tx.organization.create({
        data: { ...parsed.data, ownerId: req.user.userId },
      });
      const user = await tx.user.update({
        where: { id: req.user.userId },
        data: { role: 'ADMIN' },
        select: publicUser,
      });
      return { organization, user };
    });

    res.status(201).json({
      message: 'Organization created successfully',
      organization,
      user,
      token: signFreshToken(user),
    });
  } catch (err) {
    if (err.code === 'P2002') {
      return res.status(409).json({ message: 'You already own an organization' });
    }
    res.status(500).json({ message: 'Server error' });
  }
};

exports.getMyOrganization = async (req, res) => {
  try {
    const organization = await prisma.organization.findUnique({
      where: { ownerId: req.user.userId },
    });
    if (!organization) {
      return res.status(404).json({ message: 'Organization not found' });
    }
    res.status(200).json({ organization });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.updateMyOrganization = async (req, res) => {
  const parsed = updateOrganizationSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  try {
    const organization = await prisma.organization.update({
      where: { id: req.organization.id },
      data: parsed.data,
    });
    res.status(200).json({ organization });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.listOrganizations = async (req, res) => {
  const parsed = listQuerySchema.safeParse(req.query);
  if (!parsed.success) return validationError(res, parsed);

  const { q, category, city } = parsed.data;
  const where = {};

  if (q) {
    where.OR = [
      { name: { contains: q, mode: 'insensitive' } },
      { description: { contains: q, mode: 'insensitive' } },
      { city: { contains: q, mode: 'insensitive' } },
    ];
  }
  if (category) where.category = category;
  if (city) where.city = { equals: city, mode: 'insensitive' };

  try {
    const organizations = await prisma.organization.findMany({
      where,
      orderBy: { createdAt: 'desc' },
      include: { _count: availableSlotsCount() },
    });
    res.status(200).json({ organizations: organizations.map(withAvailableSlotsCount) });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.getOrganization = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid organization id' });
  }

  try {
    const organization = await prisma.organization.findUnique({
      where: { id },
      include: { _count: availableSlotsCount() },
    });
    if (!organization) {
      return res.status(404).json({ message: 'Organization not found' });
    }
    res.status(200).json({ organization: withAvailableSlotsCount(organization) });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};
