const { z } = require('zod');
const prisma = require('../db');

const dateSchema = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Date must be YYYY-MM-DD');
const timeSchema = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Time must be HH:MM');

const createSlotSchema = z.object({
  date: dateSchema,
  startTime: timeSchema,
  endTime: timeSchema,
});

const updateSlotSchema = z.object({
  date: dateSchema.optional(),
  startTime: timeSchema.optional(),
  endTime: timeSchema.optional(),
});

const parseDate = (date) => new Date(`${date}T00:00:00.000Z`);

const withHasBookings = (slot) => {
  const { _count, ...rest } = slot;
  return { ...rest, hasBookings: _count.bookings > 0 };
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
  const { date, status } = req.query;
  const where = {};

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
      include: { _count: { select: { bookings: true } } },
    });
    res.status(200).json(slots.map(withHasBookings));
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.createSlot = async (req, res) => {
  const parsed = createSlotSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  const { date, startTime, endTime } = parsed.data;
  if (endTime <= startTime) {
    return res.status(400).json({ message: 'endTime must be after startTime' });
  }

  try {
    const slot = await prisma.appointmentSlot.create({
      data: { date: parseDate(date), startTime, endTime },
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
    if (slot._count.bookings > 0) {
      return res.status(409).json({ message: 'Cannot delete a slot with existing bookings' });
    }

    await prisma.appointmentSlot.delete({ where: { id } });
    res.status(200).json({ message: 'Slot deleted successfully' });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};
