const crypto = require('crypto');
const { z } = require('zod');
const prisma = require('../db');

const createBookingSchema = z.object({
  slotId: z.number().int().positive(),
});

const checkInSchema = z.object({
  qrToken: z.string().min(1),
});

const newQrToken = () => crypto.randomBytes(32).toString('hex');

const userSelect = { select: { id: true, name: true, email: true } };
const organizationSelect = { select: { id: true, name: true, category: true, city: true, address: true } };
const slotInclude = { include: { organization: organizationSelect } };

const httpError = (status, message) => {
  const err = new Error(message);
  err.status = status;
  return err;
};

const today = () => {
  const now = new Date();
  return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
};

exports.createBooking = async (req, res) => {
  const parsed = createBookingSchema.safeParse(req.body);
  if (!parsed.success) {
    return res.status(400).json({
      message: 'Validation failed',
      errors: parsed.error.issues.map((issue) => ({
        path: issue.path.join('.'),
        message: issue.message,
      })),
    });
  }

  const { slotId } = parsed.data;

  try {
    const booking = await prisma.$transaction(async (tx) => {
      const slot = await tx.appointmentSlot.findUnique({ where: { id: slotId } });
      if (!slot) throw httpError(404, 'Slot not found');
      if (slot.status !== 'AVAILABLE') throw httpError(409, 'Slot is already booked');

      await tx.appointmentSlot.update({ where: { id: slotId }, data: { status: 'BOOKED' } });
      return tx.booking.create({
        data: { userId: req.user.userId, slotId, status: 'CONFIRMED', qrToken: newQrToken() },
        include: { slot: true },
      });
    });

    res.status(201).json(booking);
  } catch (err) {
    if (err.status) return res.status(err.status).json({ message: err.message });
    if (err.code === 'P2002') {
      return res.status(409).json({ message: 'Slot is already booked' });
    }
    res.status(500).json({ message: 'Server error' });
  }
};

exports.cancelBooking = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid booking id' });
  }

  try {
    const booking = await prisma.$transaction(async (tx) => {
      const existing = await tx.booking.findUnique({ where: { id } });
      if (!existing) throw httpError(404, 'Booking not found');
      if (existing.userId !== req.user.userId && req.user.role !== 'ADMIN') {
        throw httpError(403, 'You can only cancel your own bookings');
      }
      if (existing.status !== 'CONFIRMED') {
        throw httpError(400, 'Booking is already cancelled');
      }

      await tx.appointmentSlot.update({
        where: { id: existing.slotId },
        data: { status: 'AVAILABLE' },
      });
      return tx.booking.update({
        where: { id },
        data: { status: 'CANCELLED' },
        include: { slot: true },
      });
    });

    res.status(200).json(booking);
  } catch (err) {
    if (err.status) return res.status(err.status).json({ message: err.message });
    res.status(500).json({ message: 'Server error' });
  }
};

exports.myBookings = async (req, res) => {
  const { filter } = req.query;
  const where = { userId: req.user.userId };

  if (filter === 'upcoming') {
    where.status = 'CONFIRMED';
    where.slot = { date: { gte: today() } };
  } else if (filter && filter !== 'history') {
    return res.status(400).json({ message: 'filter must be upcoming or history' });
  }

  try {
    const bookings = await prisma.booking.findMany({
      where,
      include: { slot: slotInclude },
      orderBy: { createdAt: 'desc' },
    });
    res.status(200).json(bookings);
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.getBookingQr = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid booking id' });
  }

  try {
    const include = { slot: slotInclude, user: userSelect };
    let booking = await prisma.booking.findUnique({ where: { id }, include });
    if (!booking) return res.status(404).json({ message: 'Booking not found' });
    if (booking.userId !== req.user.userId && req.user.role !== 'ADMIN') {
      return res.status(403).json({ message: 'You can only view your own bookings' });
    }

    // shortcut: legacy CONFIRMED bookings get a token lazily, backfill in SQL if this becomes hot
    if (!booking.qrToken && booking.status === 'CONFIRMED') {
      booking = await prisma.booking.update({
        where: { id },
        data: { qrToken: newQrToken() },
        include,
      });
    }

    res.status(200).json({
      bookingId: booking.id,
      qrToken: booking.qrToken,
      status: booking.status,
      checkedInAt: booking.checkedInAt,
      slot: booking.slot,
      user: booking.user,
    });
  } catch (err) {
    if (err.code === 'P2002') {
      return res.status(409).json({ message: 'Could not generate QR code, please retry' });
    }
    res.status(500).json({ message: 'Server error' });
  }
};

exports.checkIn = async (req, res) => {
  const parsed = checkInSchema.safeParse(req.body);
  if (!parsed.success) {
    return res.status(400).json({
      message: 'Validation failed',
      errors: parsed.error.issues.map((issue) => ({
        path: issue.path.join('.'),
        message: issue.message,
      })),
    });
  }

  try {
    const include = { slot: true, user: userSelect };
    const booking = await prisma.booking.findUnique({
      where: { qrToken: parsed.data.qrToken },
      include,
    });
    if (!booking) return res.status(404).json({ message: 'Invalid QR code' });
    if (booking.slot.organizationId !== req.organization.id) {
      return res.status(403).json({ message: 'This QR ticket belongs to a different organization' });
    }

    if (booking.status === 'CHECKED_IN') {
      return res.status(409).json({ message: 'Customer is already checked in' });
    }
    if (booking.status === 'CANCELLED') {
      return res.status(400).json({ message: 'Booking has been cancelled' });
    }
    if (booking.status === 'NO_SHOW') {
      return res.status(400).json({ message: 'Booking was marked as no-show' });
    }
    if (booking.status === 'COMPLETED') {
      return res.status(400).json({ message: 'Booking is already completed' });
    }

    const updated = await prisma.booking.update({
      where: { id: booking.id },
      data: { status: 'CHECKED_IN', checkedInAt: new Date() },
      include,
    });

    res.status(200).json({ message: 'Check-in successful', booking: updated });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.listCheckIns = async (req, res) => {
  try {
    const bookings = await prisma.booking.findMany({
      where: { status: 'CHECKED_IN', slot: { organizationId: req.organization.id } },
      include: { slot: true, user: userSelect },
      orderBy: { checkedInAt: 'desc' },
    });
    res.status(200).json(bookings);
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.listBookings = async (req, res) => {
  try {
    const bookings = await prisma.booking.findMany({
      where: { slot: { organizationId: req.organization.id } },
      include: {
        slot: true,
        user: { select: { id: true, name: true, email: true, role: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
    res.status(200).json(bookings);
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};
