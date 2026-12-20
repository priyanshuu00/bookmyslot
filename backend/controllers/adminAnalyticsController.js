const { z } = require('zod');
const prisma = require('../db');
const { notifyBookingCancellation } = require('./bookingController');

const envInt = (name, fallback) => {
  const value = Number.parseInt(process.env[name], 10);
  return Number.isInteger(value) && value >= 0 ? value : fallback;
};

const warningThreshold = envInt('NO_SHOW_WARNING_THRESHOLD', 2);
const flagThreshold = envInt('NO_SHOW_FLAG_THRESHOLD', 3);

// Never auto-bans a user, it only labels them for the admin.
const getAttendanceFlag = (noShowCount) => {
  if (noShowCount >= flagThreshold) return 'FLAGGED';
  if (noShowCount >= warningThreshold) return 'WARNING';
  return 'NORMAL';
};

const userSelect = { select: { id: true, name: true, email: true } };
const statusFields = {
  CONFIRMED: 'confirmed',
  CHECKED_IN: 'checkedIn',
  COMPLETED: 'completed',
  CANCELLED: 'cancelled',
  NO_SHOW: 'noShows',
};
const FINAL_STATUSES = ['CANCELLED', 'COMPLETED', 'NO_SHOW'];

const emptyStats = () => ({
  totalBookings: 0,
  confirmed: 0,
  checkedIn: 0,
  completed: 0,
  cancelled: 0,
  noShows: 0,
});

const percent = (part, total) => (total === 0 ? 0 : Math.round((part / total) * 10000) / 100);

const updateStatusSchema = z.object({
  status: z.enum(['COMPLETED', 'NO_SHOW', 'CANCELLED']),
});

exports.updateBookingStatus = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid booking id' });
  }

  const parsed = updateStatusSchema.safeParse(req.body);
  if (!parsed.success) {
    return res.status(400).json({
      message: 'Validation failed',
      errors: parsed.error.issues.map((issue) => ({
        path: issue.path.join('.'),
        message: issue.message,
      })),
    });
  }

  const { status } = parsed.data;

  try {
    const include = { slot: true, user: userSelect };
    const existing = await prisma.booking.findUnique({
      where: { id },
      include: { slot: { select: { organizationId: true } } },
    });
    if (!existing) return res.status(404).json({ message: 'Booking not found' });
    if (existing.slot.organizationId !== req.organization.id) {
      return res.status(403).json({ message: 'You do not have access to this booking' });
    }
    if (FINAL_STATUSES.includes(existing.status)) {
      return res.status(400).json({ message: 'Booking status cannot be changed once finalized' });
    }
    if (existing.status === 'CHECKED_IN' && status !== 'COMPLETED') {
      return res.status(400).json({ message: 'Checked-in bookings can only be completed' });
    }

    const data = { status };
    if (status === 'COMPLETED') data.completedAt = new Date();
    if (status === 'NO_SHOW') data.noShowAt = new Date();

    const booking = await prisma.$transaction(async (tx) => {
      if (status === 'CANCELLED') {
        await tx.appointmentSlot.update({
          where: { id: existing.slotId },
          data: { status: 'AVAILABLE' },
        });
      }
      return tx.booking.update({ where: { id }, data, include });
    });

    if (status === 'CANCELLED') notifyBookingCancellation(id);
    res.status(200).json({ message: 'Booking status updated', booking });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.analytics = async (req, res) => {
  try {
    const orgWhere = { slot: { organizationId: req.organization.id } };
    const [statusGroups, scheduleRows, noShowByUser] = await Promise.all([
      prisma.booking.groupBy({ by: ['status'], where: orgWhere, _count: { id: true } }),
      prisma.booking.findMany({ where: orgWhere, select: { slot: { select: { date: true, startTime: true } } } }),
      prisma.booking.groupBy({
        by: ['userId'],
        where: { ...orgWhere, status: 'NO_SHOW' },
        _count: { id: true },
      }),
    ]);

    const counts = emptyStats();
    let totalAppointments = 0;
    for (const row of statusGroups) {
      counts[statusFields[row.status]] += row._count.id;
      totalAppointments += row._count.id;
    }

    const days = [];
    const now = new Date();
    for (let i = 6; i >= 0; i -= 1) {
      const day = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() - i));
      days.push(day.toISOString().slice(0, 10));
    }

    const dailyCounts = new Map(days.map((day) => [day, 0]));
    const timeCounts = new Map();
    for (const row of scheduleRows) {
      const day = row.slot.date.toISOString().slice(0, 10);
      if (dailyCounts.has(day)) dailyCounts.set(day, dailyCounts.get(day) + 1);
      timeCounts.set(row.slot.startTime, (timeCounts.get(row.slot.startTime) || 0) + 1);
    }

    res.status(200).json({
      summary: {
        totalAppointments,
        confirmed: counts.confirmed,
        checkedIn: counts.checkedIn,
        completed: counts.completed,
        cancelled: counts.cancelled,
        noShows: counts.noShows,
        attendanceRate: percent(counts.completed + counts.checkedIn, totalAppointments),
        noShowRate: percent(counts.noShows, totalAppointments),
      },
      dailyTrends: days.map((date) => ({ date, count: dailyCounts.get(date) })),
      popularTimes: [...timeCounts]
        .map(([startTime, count]) => ({ startTime, count }))
        .sort((a, b) => b.count - a.count || a.startTime.localeCompare(b.startTime))
        .slice(0, 5),
      flaggedCustomersCount: noShowByUser.filter((row) => row._count.id >= flagThreshold).length,
    });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.noShows = async (req, res) => {
  try {
    const orgWhere = { slot: { organizationId: req.organization.id } };
    const [records, statusGroups] = await Promise.all([
      prisma.booking.findMany({
        where: { ...orgWhere, status: 'NO_SHOW' },
        include: { slot: true, user: userSelect },
        orderBy: { noShowAt: 'desc' },
      }),
      prisma.booking.groupBy({ by: ['userId', 'status'], where: orgWhere, _count: { id: true } }),
    ]);

    const statsByUser = new Map();
    for (const row of statusGroups) {
      const stats = statsByUser.get(row.userId) || emptyStats();
      stats.totalBookings += row._count.id;
      stats[statusFields[row.status]] += row._count.id;
      statsByUser.set(row.userId, stats);
    }

    const withNoShows = [...statsByUser]
      .filter(([, stats]) => stats.noShows >= 1)
      .map(([userId, stats]) => ({ userId, ...stats }));

    const users = await prisma.user.findMany({
      where: { id: { in: withNoShows.map((c) => c.userId) } },
      select: { id: true, name: true, email: true },
    });
    const usersById = new Map(users.map((user) => [user.id, user]));

    const customerSummary = withNoShows
      .map((c) => {
        const user = usersById.get(c.userId) || {};
        return {
          userId: c.userId,
          name: user.name,
          email: user.email,
          totalBookings: c.totalBookings,
          completed: c.completed,
          cancelled: c.cancelled,
          noShows: c.noShows,
          flagStatus: getAttendanceFlag(c.noShows),
        };
      })
      .sort((a, b) => b.noShows - a.noShows);

    res.status(200).json({
      thresholds: { warning: warningThreshold, flag: flagThreshold },
      records,
      customerSummary,
    });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.customerHistory = async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Invalid customer id' });
  }

  try {
    const customer = await prisma.user.findUnique({ where: { id }, select: userSelect.select });
    if (!customer) return res.status(404).json({ message: 'Customer not found' });

    const bookings = await prisma.booking.findMany({
      where: { userId: id, slot: { organizationId: req.organization.id } },
      include: { slot: true },
      orderBy: { createdAt: 'desc' },
    });

    const stats = emptyStats();
    for (const booking of bookings) {
      stats.totalBookings += 1;
      stats[statusFields[booking.status]] += 1;
    }

    res.status(200).json({
      customer,
      stats: { ...stats, flagStatus: getAttendanceFlag(stats.noShows) },
      bookings,
    });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};
