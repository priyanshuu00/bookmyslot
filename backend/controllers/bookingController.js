const crypto = require('crypto');
const { z } = require('zod');
const prisma = require('../db');
const emailService = require('../utils/emailService');
const offerService = require('../utils/offerService');

const createBookingSchema = z.object({
  slotId: z.number().int().positive(),
});

const rescheduleBookingSchema = z.object({
  newSlotId: z.number().int().positive(),
});

const checkInSchema = z.object({
  qrToken: z.string().min(1),
});

const newQrToken = () => crypto.randomBytes(32).toString('hex');

const newMeetingUrl = () => `https://meet.jit.si/BookMySlot-${crypto.randomBytes(16).toString('hex')}`;

const timezoneOffsetMinutes = () => {
  const value = Number(process.env.APP_TIMEZONE_OFFSET_MINUTES ?? 330);
  return Number.isFinite(value) ? value : 330;
};

// slot.date is a date-only value and startTime/endTime are local HH:MM strings
const slotTimesUtc = (slot) => {
  const offsetMs = timezoneOffsetMinutes() * 60 * 1000;
  const day = slot.date.toISOString().slice(0, 10);
  return {
    startUtc: new Date(Date.parse(`${day}T${slot.startTime}:00.000Z`) - offsetMs),
    endUtc: new Date(Date.parse(`${day}T${slot.endTime}:00.000Z`) - offsetMs),
  };
};

const slotWindow = (slot) => {
  const { startUtc, endUtc } = slotTimesUtc(slot);
  return {
    unlockAt: new Date(startUtc.getTime() - 5 * 60 * 1000),
    expiresAt: new Date(endUtc.getTime() + 15 * 60 * 1000),
  };
};

// meetingUrl only leaves the server through the time-gated meeting/join endpoints
const publicBooking = ({ meetingUrl, ...booking }) => ({
  ...booking,
  isOnline: booking.slot.mode === 'ONLINE',
});

const canAccessMeeting = async (booking, req) => {
  if (booking.userId === req.user.userId) return true;
  if (req.user.role !== 'ADMIN') return false;
  const organization = await prisma.organization.findUnique({
    where: { ownerId: req.user.userId },
  });
  return !!organization && organization.id === booking.slot.organizationId;
};

const userSelect = { select: { id: true, name: true, email: true } };
const organizationSelect = { select: { id: true, name: true, category: true, city: true, address: true } };
const slotInclude = { include: { organization: organizationSelect } };

const notificationInclude = {
  user: { select: { name: true, email: true, emailNotifications: true } },
  slot: { include: { organization: { select: { name: true, address: true } } } },
};

const slotDateTime = (slot) => ({
  date: slot.date.toISOString().slice(0, 10),
  startTime: slot.startTime,
  endTime: slot.endTime,
});

// Fire-and-forget: errors are logged, never thrown to the caller.
exports.notifyBookingConfirmation = async (bookingId) => {
  try {
    const booking = await prisma.booking.findUnique({
      where: { id: bookingId },
      include: notificationInclude,
    });
    if (!booking || booking.user.emailNotifications !== true) return;
    await emailService.sendBookingConfirmationEmail({
      to: booking.user.email,
      name: booking.user.name,
      organizationName: booking.slot.organization?.name,
      address: booking.slot.organization?.address,
      ...slotDateTime(booking.slot),
      mode: booking.slot.mode,
      serviceName: booking.slot.serviceName,
      price: booking.slot.price,
    });
  } catch (err) {
    console.error('Booking confirmation email failed:', err.message);
  }
};

exports.notifyBookingCancellation = async (bookingId) => {
  try {
    const booking = await prisma.booking.findUnique({
      where: { id: bookingId },
      include: notificationInclude,
    });
    if (!booking || booking.user.emailNotifications !== true) return;
    await emailService.sendBookingCancellationEmail({
      to: booking.user.email,
      name: booking.user.name,
      organizationName: booking.slot.organization?.name,
      ...slotDateTime(booking.slot),
    });
  } catch (err) {
    console.error('Booking cancellation email failed:', err.message);
  }
};

const orgAlertInclude = {
  user: { select: { name: true, email: true } },
  slot: {
    include: {
      organization: {
        select: {
          name: true,
          notifyOnNewBooking: true,
          notifyOnCancellation: true,
          owner: { select: { email: true } },
        },
      },
    },
  },
};

const notifyOrgNewBooking = async (bookingId) => {
  try {
    const booking = await prisma.booking.findUnique({
      where: { id: bookingId },
      include: orgAlertInclude,
    });
    const organization = booking?.slot.organization;
    if (!organization || organization.notifyOnNewBooking !== true || !organization.owner?.email) return;
    await emailService.sendOrgNewBookingAlertEmail({
      to: organization.owner.email,
      organizationName: organization.name,
      customerName: booking.user.name,
      customerEmail: booking.user.email,
      ...slotDateTime(booking.slot),
      mode: booking.slot.mode,
      serviceName: booking.slot.serviceName,
      price: booking.slot.price,
    });
  } catch (err) {
    console.error('Organization new booking alert failed:', err.message);
  }
};

const notifyOrgCancellation = async (bookingId) => {
  try {
    const booking = await prisma.booking.findUnique({
      where: { id: bookingId },
      include: orgAlertInclude,
    });
    const organization = booking?.slot.organization;
    if (!organization || organization.notifyOnCancellation !== true || !organization.owner?.email) return;
    await emailService.sendOrgCancellationAlertEmail({
      to: organization.owner.email,
      organizationName: organization.name,
      customerName: booking.user.name,
      customerEmail: booking.user.email,
      ...slotDateTime(booking.slot),
    });
  } catch (err) {
    console.error('Organization cancellation alert failed:', err.message);
  }
};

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
      const slot = await tx.appointmentSlot.findUnique({
        where: { id: slotId },
        include: {
          organization: {
            select: {
              id: true,
              advanceBookingDays: true,
              notifyOnNewBooking: true,
              owner: { select: { email: true } },
            },
          },
        },
      });
      if (!slot) throw httpError(404, 'Slot not found');
      if (slot.status !== 'AVAILABLE') throw httpError(409, 'Slot is already booked');

      if (slot.organization) {
        const blocked = await tx.blockedDate.findUnique({
          where: {
            organizationId_date: {
              organizationId: slot.organization.id,
              date: slot.date.toISOString().slice(0, 10),
            },
          },
        });
        if (blocked) throw httpError(400, 'This date is unavailable for booking.');

        const lastBookableDay =
          today().getTime() + slot.organization.advanceBookingDays * 24 * 60 * 60 * 1000;
        if (slot.date.getTime() > lastBookableDay) {
          throw httpError(
            400,
            `Bookings can only be made up to ${slot.organization.advanceBookingDays} days in advance.`
          );
        }
      }

      await tx.appointmentSlot.update({ where: { id: slotId }, data: { status: 'BOOKED' } });
      return tx.booking.create({
        data: {
          userId: req.user.userId,
          slotId,
          status: 'CONFIRMED',
          qrToken: newQrToken(),
          meetingUrl: slot.mode === 'ONLINE' ? newMeetingUrl() : null,
        },
        include: { slot: true },
      });
    });

    exports.notifyBookingConfirmation(booking.id);
    notifyOrgNewBooking(booking.id);
    res.status(201).json(publicBooking(booking));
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
      const existing = await tx.booking.findUnique({
        where: { id },
        include: {
          slot: { include: { organization: { select: { cancellationCutoffHours: true } } } },
        },
      });
      if (!existing) throw httpError(404, 'Booking not found');
      if (existing.userId !== req.user.userId && req.user.role !== 'ADMIN') {
        throw httpError(403, 'You can only cancel your own bookings');
      }
      if (existing.status !== 'CONFIRMED') {
        throw httpError(400, 'Booking is already cancelled');
      }

      const cutoffHours = existing.slot.organization?.cancellationCutoffHours ?? 0;
      if (cutoffHours > 0) {
        const { startUtc } = slotTimesUtc(existing.slot);
        if (startUtc.getTime() - Date.now() < cutoffHours * 60 * 60 * 1000) {
          throw httpError(
            400,
            `Cancellations must be made at least ${cutoffHours} hours before the appointment.`
          );
        }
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

    exports.notifyBookingCancellation(booking.id);
    notifyOrgCancellation(booking.id);
    res.status(200).json(booking);
  } catch (err) {
    if (err.status) return res.status(err.status).json({ message: err.message });
    res.status(500).json({ message: 'Server error' });
  }
};

const notifyBookingRescheduled = ({ oldSlot, newSlot, user, organization }) => {
  (async () => {
    try {
      await offerService.offerSlotToNextInLine(oldSlot.id);
    } catch (err) {
      console.error('Waitlist rollover failed:', err.message);
    }

    try {
      if (user.emailNotifications === true) {
        await emailService.sendBookingRescheduledEmail({
          to: user.email,
          name: user.name,
          organizationName: organization?.name,
          oldDate: oldSlot.date.toISOString().slice(0, 10),
          oldStartTime: oldSlot.startTime,
          newDate: newSlot.date.toISOString().slice(0, 10),
          newStartTime: newSlot.startTime,
          newEndTime: newSlot.endTime,
          mode: newSlot.mode,
          address: organization?.address,
          serviceName: newSlot.serviceName,
          price: newSlot.price,
        });
      }
    } catch (err) {
      console.error('Booking rescheduled email failed:', err.message);
    }

    try {
      const notifyOrg =
        organization?.notifyOnNewBooking === true || organization?.notifyOnCancellation === true;
      if (notifyOrg && organization.owner?.email) {
        await emailService.sendOrgRescheduleAlertEmail({
          to: organization.owner.email,
          organizationName: organization.name,
          customerName: user.name,
          customerEmail: user.email,
          oldDate: oldSlot.date.toISOString().slice(0, 10),
          oldStartTime: oldSlot.startTime,
          newDate: newSlot.date.toISOString().slice(0, 10),
          newStartTime: newSlot.startTime,
          newEndTime: newSlot.endTime,
        });
      }
    } catch (err) {
      console.error('Organization reschedule alert failed:', err.message);
    }
  })();
};

exports.rescheduleBooking = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid booking id' });
  }

  const parsed = rescheduleBookingSchema.safeParse(req.body);
  if (!parsed.success) {
    return res.status(400).json({
      message: 'Validation failed',
      errors: parsed.error.issues.map((issue) => ({
        path: issue.path.join('.'),
        message: issue.message,
      })),
    });
  }

  const { newSlotId } = parsed.data;

  try {
    await offerService.expireStaleOffersAndRollover();

    const result = await prisma.$transaction(async (tx) => {
      const booking = await tx.booking.findUnique({
        where: { id },
        include: {
          slot: {
            include: {
              organization: { include: { owner: { select: { email: true } } } },
            },
          },
          user: { select: { id: true, name: true, email: true, emailNotifications: true } },
        },
      });
      if (!booking) throw httpError(404, 'Booking not found');
      if (booking.userId !== req.user.userId) {
        throw httpError(403, 'You can only reschedule your own bookings');
      }
      if (booking.status !== 'CONFIRMED') {
        throw httpError(400, 'Only confirmed bookings can be rescheduled');
      }
      if (booking.rescheduledCount >= 2) {
        throw httpError(400, 'This booking has reached the maximum of 2 reschedules');
      }
      if (newSlotId === booking.slotId) {
        throw httpError(400, 'Please select a different time slot');
      }

      const organization = booking.slot.organization;
      const cutoffHours = organization?.cancellationCutoffHours ?? 0;
      if (cutoffHours > 0) {
        const { startUtc } = slotTimesUtc(booking.slot);
        if (startUtc.getTime() - Date.now() < cutoffHours * 60 * 60 * 1000) {
          throw httpError(
            400,
            `Rescheduling must be done at least ${cutoffHours} hours before the appointment.`
          );
        }
      }

      const newSlot = await tx.appointmentSlot.findUnique({ where: { id: newSlotId } });
      if (!newSlot) throw httpError(404, 'Slot not found');
      if (newSlot.organizationId !== booking.slot.organizationId) {
        throw httpError(400, 'You can only reschedule to another slot in the same organization');
      }
      if (newSlot.status !== 'AVAILABLE') {
        throw httpError(409, 'Selected slot is no longer available');
      }

      if (organization) {
        const blocked = await tx.blockedDate.findUnique({
          where: {
            organizationId_date: {
              organizationId: organization.id,
              date: newSlot.date.toISOString().slice(0, 10),
            },
          },
        });
        if (blocked) throw httpError(400, 'This date is unavailable for booking');

        const lastBookableDay =
          today().getTime() + organization.advanceBookingDays * 24 * 60 * 60 * 1000;
        if (newSlot.date.getTime() > lastBookableDay) {
          throw httpError(
            400,
            `Bookings can only be made up to ${organization.advanceBookingDays} days in advance.`
          );
        }
      }

      const now = new Date();
      const activeOffer = await tx.slotOffer.findFirst({
        where: {
          slotId: newSlotId,
          status: 'PENDING',
          expiresAt: { gt: now },
          userId: { not: req.user.userId },
        },
      });
      if (activeOffer) {
        throw httpError(409, 'This slot is currently reserved for a waitlisted customer');
      }

      const { startUtc } = slotTimesUtc(newSlot);
      if (startUtc.getTime() <= now.getTime()) {
        throw httpError(400, 'Selected slot is in the past');
      }

      const oldSlotUpdated = await tx.appointmentSlot.updateMany({
        where: { id: booking.slotId, status: 'BOOKED' },
        data: { status: 'AVAILABLE' },
      });
      if (oldSlotUpdated.count !== 1) {
        throw httpError(409, 'This booking slot is no longer active');
      }

      const newSlotUpdated = await tx.appointmentSlot.updateMany({
        where: { id: newSlotId, status: 'AVAILABLE' },
        data: { status: 'BOOKED' },
      });
      if (newSlotUpdated.count !== 1) {
        throw httpError(409, 'Selected slot is no longer available');
      }

      const updated = await tx.booking.update({
        where: { id },
        data: {
          slotId: newSlotId,
          rescheduledCount: { increment: 1 },
          confirmedArrivalAt: null,
          meetingUrl: newSlot.mode === 'ONLINE' ? newMeetingUrl() : null,
        },
        include: { slot: slotInclude },
      });

      await tx.slotOffer.updateMany({
        where: {
          slotId: newSlotId,
          userId: req.user.userId,
          status: 'PENDING',
          expiresAt: { gt: now },
        },
        data: { status: 'ACCEPTED' },
      });

      return {
        booking: updated,
        oldSlot: booking.slot,
        newSlot,
        user: booking.user,
        organization,
      };
    });

    notifyBookingRescheduled(result);

    res.status(200).json({
      message: 'Appointment rescheduled successfully',
      booking: publicBooking(result.booking),
    });
  } catch (err) {
    if (err.status) return res.status(err.status).json({ message: err.message });
    if (err.code === 'P2002') {
      return res.status(409).json({ message: 'Selected slot is already booked' });
    }
    console.error(err);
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
    res.status(200).json(bookings.map(publicBooking));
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
    res.status(200).json(bookings.map(publicBooking));
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.getBookingMeeting = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid booking id' });
  }

  try {
    const booking = await prisma.booking.findUnique({
      where: { id },
      include: { slot: true },
    });
    if (!booking) return res.status(404).json({ message: 'Booking not found' });
    if (!(await canAccessMeeting(booking, req))) {
      return res.status(403).json({ message: 'You do not have access to this meeting' });
    }
    if (booking.slot.mode !== 'ONLINE') {
      return res.status(400).json({ message: 'This booking is not an online session' });
    }
    if (!['CONFIRMED', 'CHECKED_IN'].includes(booking.status)) {
      return res.status(400).json({ message: 'This booking is no longer active' });
    }

    const now = Date.now();
    const { unlockAt, expiresAt } = slotWindow(booking.slot);

    if (now < unlockAt.getTime()) {
      return res.status(200).json({
        unlocked: false,
        status: 'LOCKED',
        unlockAt,
        unlocksInSeconds: Math.ceil((unlockAt.getTime() - now) / 1000),
        meetingUrl: null,
        message: 'Meeting link unlocks 5 minutes before the appointment.',
      });
    }

    if (now > expiresAt.getTime()) {
      return res.status(200).json({
        unlocked: false,
        status: 'EXPIRED',
        unlockAt,
        expiresAt,
        unlocksInSeconds: 0,
        meetingUrl: null,
        message: 'This online session window has ended.',
      });
    }

    res.status(200).json({
      unlocked: true,
      status: 'UNLOCKED',
      unlockAt,
      expiresAt,
      unlocksInSeconds: 0,
      meetingUrl: booking.meetingUrl,
    });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.joinBookingMeeting = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid booking id' });
  }

  try {
    const booking = await prisma.booking.findUnique({
      where: { id },
      include: { slot: true },
    });
    if (!booking) return res.status(404).json({ message: 'Booking not found' });
    if (!(await canAccessMeeting(booking, req))) {
      return res.status(403).json({ message: 'You do not have access to this meeting' });
    }
    if (booking.slot.mode !== 'ONLINE') {
      return res.status(400).json({ message: 'This booking is not an online session' });
    }
    if (!['CONFIRMED', 'CHECKED_IN'].includes(booking.status)) {
      return res.status(400).json({ message: 'This booking is no longer active' });
    }

    const now = Date.now();
    const { unlockAt, expiresAt } = slotWindow(booking.slot);
    if (now < unlockAt.getTime() || now > expiresAt.getTime()) {
      return res.status(403).json({ message: 'Meeting link is not available right now' });
    }

    let bookingStatus = booking.status;
    if (booking.userId === req.user.userId && booking.status === 'CONFIRMED') {
      await prisma.booking.updateMany({
        where: { id, status: 'CONFIRMED' },
        data: { status: 'CHECKED_IN', checkedInAt: new Date() },
      });
      const updated = await prisma.booking.findUnique({ where: { id }, select: { status: true } });
      bookingStatus = updated.status;
    }

    res.status(200).json({
      unlocked: true,
      meetingUrl: booking.meetingUrl,
      bookingStatus,
    });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};
