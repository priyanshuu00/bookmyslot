const { z } = require('zod');
const prisma = require('../db');

const dateSchema = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Date must be YYYY-MM-DD');
const timeSchema = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Time must be HH:MM');

const serviceNameSchema = z
  .string()
  .trim()
  .max(80)
  .transform((value) => (value === '' ? null : value))
  .nullish();
const priceSchema = z.number().int().min(0).max(1000000).nullish();

const createSlotSchema = z.object({
  date: dateSchema,
  startTime: timeSchema,
  endTime: timeSchema,
  mode: z.enum(['IN_PERSON', 'ONLINE']).default('IN_PERSON'),
  serviceName: serviceNameSchema,
  price: priceSchema,
});

const updateSlotSchema = z.object({
  date: dateSchema.optional(),
  startTime: timeSchema.optional(),
  endTime: timeSchema.optional(),
  mode: z.enum(['IN_PERSON', 'ONLINE']).optional(),
  serviceName: serviceNameSchema,
  price: priceSchema,
});

const parseDate = (date) => new Date(`${date}T00:00:00.000Z`);

const withHasBookings = (slot) => {
  const { _count, ...rest } = slot;
  return { ...rest, hasBookings: _count.bookings > 0 };
};

const todayDateOnly = () => {
  const now = new Date();
  return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
};

const dayKey = (date) => date.toISOString().slice(0, 10);

// Customers never see slots on blocked dates or beyond an org's advance booking window.
const applyCustomerBookingRules = async (slots) => {
  const organizationIds = [...new Set(slots.map((slot) => slot.organizationId).filter(Boolean))];
  if (organizationIds.length === 0) return slots;

  const [organizations, blockedDates] = await Promise.all([
    prisma.organization.findMany({
      where: { id: { in: organizationIds } },
      select: { id: true, advanceBookingDays: true },
    }),
    prisma.blockedDate.findMany({
      where: { organizationId: { in: organizationIds } },
      select: { organizationId: true, date: true },
    }),
  ]);

  const advanceDays = new Map(organizations.map((org) => [org.id, org.advanceBookingDays]));
  const blocked = new Set(blockedDates.map((row) => `${row.organizationId}|${row.date}`));
  const today = todayDateOnly().getTime();

  return slots.filter((slot) => {
    const days = advanceDays.get(slot.organizationId);
    if (days === undefined) return true;
    if (blocked.has(`${slot.organizationId}|${dayKey(slot.date)}`)) return false;
    return slot.date.getTime() <= today + days * 24 * 60 * 60 * 1000;
  });
};

const validationError = (res, parsed) =>
  res.status(400).json({
    message: 'Validation failed',
    errors: parsed.error.issues.map((issue) => ({
      path: issue.path.join('.'),
      message: issue.message,
    })),
  });

exports.listSlots = async (req, res) => {
  const { date, status, organizationId, mine } = req.query;
  const where = {};

  if (mine === 'true') {
    if (req.user.role !== 'ADMIN') {
      return res.status(403).json({ message: 'Admin access required' });
    }
    const organization = await prisma.organization.findUnique({
      where: { ownerId: req.user.userId },
    });
    if (!organization) {
      return res.status(403).json({ message: 'Please create your organization profile first' });
    }
    where.organizationId = organization.id;
  } else if (organizationId !== undefined) {
    const orgId = Number(organizationId);
    if (!Number.isInteger(orgId) || orgId <= 0) {
      return res.status(400).json({ message: 'organizationId must be a positive integer' });
    }
    where.organizationId = orgId;
  }

  if (status && status !== 'ALL') {
    if (!['AVAILABLE', 'BOOKED'].includes(status)) {
      return res.status(400).json({ message: 'status must be AVAILABLE, BOOKED, or ALL' });
    }
    where.status = status;
  } else if (!status) {
    where.status = 'AVAILABLE';
  }

  if (date) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) {
      return res.status(400).json({ message: 'date must be YYYY-MM-DD' });
    }
    where.date = parseDate(date);
  }

  try {
    const slots = await prisma.appointmentSlot.findMany({
      where,
      orderBy: [{ date: 'asc' }, { startTime: 'asc' }],
      include: {
        _count: { select: { bookings: true } },
        organization: { select: { id: true, name: true, category: true, city: true, address: true } },
      },
    });
    const visible = mine === 'true' ? slots : await applyCustomerBookingRules(slots);
    res.status(200).json(visible.map(withHasBookings));
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.createSlot = async (req, res) => {
  const parsed = createSlotSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  const { date, startTime, endTime, mode } = parsed.data;
  if (endTime <= startTime) {
    return res.status(400).json({ message: 'endTime must be after startTime' });
  }

  try {
    const slot = await prisma.appointmentSlot.create({
      data: {
        date: parseDate(date),
        startTime,
        endTime,
        mode,
        serviceName: parsed.data.serviceName,
        price: parsed.data.price,
        organizationId: req.organization.id,
      },
      include: { _count: { select: { bookings: true } } },
    });
    res.status(201).json(withHasBookings(slot));
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.updateSlot = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid slot id' });
  }

  const parsed = updateSlotSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  try {
    const slot = await prisma.appointmentSlot.findUnique({ where: { id } });
    if (!slot) return res.status(404).json({ message: 'Slot not found' });
    if (slot.organizationId !== req.organization.id) {
      return res.status(403).json({ message: 'You do not have access to this slot' });
    }
    if (slot.status === 'BOOKED') {
      return res.status(409).json({ message: 'Cannot update a booked slot' });
    }

    const startTime = parsed.data.startTime ?? slot.startTime;
    const endTime = parsed.data.endTime ?? slot.endTime;
    if (endTime <= startTime) {
      return res.status(400).json({ message: 'endTime must be after startTime' });
    }

    const data = { startTime, endTime };
    if (parsed.data.date) data.date = parseDate(parsed.data.date);
    if (parsed.data.mode) data.mode = parsed.data.mode;
    if (parsed.data.serviceName !== undefined) data.serviceName = parsed.data.serviceName;
    if (parsed.data.price !== undefined) data.price = parsed.data.price;

    const updated = await prisma.appointmentSlot.update({
      where: { id },
      data,
      include: { _count: { select: { bookings: true } } },
    });
    res.status(200).json(withHasBookings(updated));
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.deleteSlot = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid slot id' });
  }

  try {
    const slot = await prisma.appointmentSlot.findUnique({
      where: { id },
      include: { _count: { select: { bookings: true } } },
    });
    if (!slot) return res.status(404).json({ message: 'Slot not found' });
    if (slot.organizationId !== req.organization.id) {
      return res.status(403).json({ message: 'You do not have access to this slot' });
    }
    if (slot._count.bookings > 0) {
      return res.status(409).json({ message: 'Cannot delete a slot with existing bookings' });
    }

    await prisma.appointmentSlot.delete({ where: { id } });
    res.status(200).json({ message: 'Slot deleted successfully' });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};
