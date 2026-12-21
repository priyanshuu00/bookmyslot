const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const { z } = require('zod');
const prisma = require('../db');

const CATEGORIES = ['CLINIC', 'SALON', 'CONSULTING', 'FITNESS', 'EDUCATION', 'OTHER'];
const DAY_KEYS = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

// Public fields only: never expose notifyOnNewBooking, notifyOnCancellation or BlockedDate.reason.
const PUBLIC_ORG_SELECT = {
  id: true,
  name: true,
  category: true,
  description: true,
  city: true,
  address: true,
  phone: true,
  workingHours: true,
  defaultSlotDuration: true,
  advanceBookingDays: true,
  cancellationCutoffHours: true,
  cancellationPolicyNote: true,
  businessCode: true,
  createdAt: true,
};

const createOrganizationSchema = z.object({
  name: z.string().trim().min(2),
  category: z.enum(CATEGORIES),
  description: z.string().trim().optional(),
  city: z.string().trim().min(1),
  address: z.string().trim().min(1),
  phone: z.string().trim().optional(),
});

const hhmmSchema = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Time must be HH:MM');

const workingHoursSchema = z
  .record(
    z.string(),
    z
      .object({
        enabled: z.boolean(),
        open: hhmmSchema,
        close: hhmmSchema,
      })
      .refine((day) => !day.enabled || day.open < day.close, {
        message: 'open must be before close',
      })
  )
  .refine((hours) => Object.keys(hours).every((key) => DAY_KEYS.includes(key)), {
    message: 'workingHours keys must be mon, tue, wed, thu, fri, sat, sun',
  });

const updateOrganizationSchema = createOrganizationSchema.partial().extend({
  workingHours: workingHoursSchema.optional(),
  defaultSlotDuration: z.number().int().min(10).max(240).optional(),
  advanceBookingDays: z.number().int().min(1).max(365).optional(),
  cancellationCutoffHours: z.number().int().min(0).max(168).optional(),
  cancellationPolicyNote: z.string().trim().max(300).nullable().optional(),
  notifyOnNewBooking: z.boolean().optional(),
  notifyOnCancellation: z.boolean().optional(),
});

const blockedDateSchema = z.object({
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Date must be YYYY-MM-DD'),
  reason: z.string().trim().max(200).optional(),
});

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

const generateUniqueBusinessCode = async (txOrPrisma, orgName) => {
  const prefix = (orgName || '').replace(/[^a-zA-Z0-9]/g, '').toUpperCase().slice(0, 8) || 'BMS';

  for (let attempt = 0; attempt < 5; attempt += 1) {
    const code = `${prefix}-${String(crypto.randomInt(0, 10000)).padStart(4, '0')}`;
    const existing = await txOrPrisma.organization.findUnique({ where: { businessCode: code } });
    if (!existing) return code;
  }
  throw new Error('Could not generate a unique business code');
};

exports.generateUniqueBusinessCode = generateUniqueBusinessCode;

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
      const businessCode = await generateUniqueBusinessCode(tx, parsed.data.name);
      const organization = await tx.organization.create({
        data: { ...parsed.data, ownerId: req.user.userId, businessCode },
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
      include: { blockedDates: { orderBy: { date: 'asc' } } },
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
      include: { blockedDates: { orderBy: { date: 'asc' } } },
    });
    res.status(200).json({ organization });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.listBlockedDates = async (req, res) => {
  try {
    const blockedDates = await prisma.blockedDate.findMany({
      where: { organizationId: req.organization.id },
      orderBy: { date: 'asc' },
    });
    res.status(200).json({ blockedDates });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.createBlockedDate = async (req, res) => {
  const parsed = blockedDateSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  try {
    const blockedDate = await prisma.blockedDate.create({
      data: { organizationId: req.organization.id, ...parsed.data },
    });
    res.status(201).json({ blockedDate });
  } catch (err) {
    if (err.code === 'P2002') {
      return res.status(409).json({ message: 'This date is already blocked' });
    }
    res.status(500).json({ message: 'Server error' });
  }
};

exports.deleteBlockedDate = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid blocked date id' });
  }

  try {
    const blockedDate = await prisma.blockedDate.findUnique({ where: { id } });
    if (!blockedDate || blockedDate.organizationId !== req.organization.id) {
      return res.status(404).json({ message: 'Blocked date not found' });
    }
    await prisma.blockedDate.delete({ where: { id } });
    res.status(200).json({ message: 'Blocked date removed' });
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
      { businessCode: { contains: q, mode: 'insensitive' } },
    ];
  }
  if (category) where.category = category;
  if (city) where.city = { equals: city, mode: 'insensitive' };

  try {
    const organizations = await prisma.organization.findMany({
      where,
      orderBy: { createdAt: 'desc' },
      select: { ...PUBLIC_ORG_SELECT, _count: availableSlotsCount() },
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
      select: { ...PUBLIC_ORG_SELECT, _count: availableSlotsCount() },
    });
    if (!organization) {
      return res.status(404).json({ message: 'Organization not found' });
    }
    res.status(200).json({ organization: withAvailableSlotsCount(organization) });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.getOrganizationByCode = async (req, res) => {
  const code = String(req.params.code || '').trim().toUpperCase();

  try {
    const organization = await prisma.organization.findUnique({
      where: { businessCode: code },
      select: { ...PUBLIC_ORG_SELECT, _count: availableSlotsCount() },
    });
    if (!organization) {
      return res.status(404).json({ message: 'No business found with that code' });
    }
    res.status(200).json({ organization: withAvailableSlotsCount(organization) });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};
