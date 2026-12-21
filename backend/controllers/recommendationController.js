const { z } = require('zod');
const prisma = require('../db');

const querySchema = z.object({
  limit: z.coerce.number().int().min(1).max(10).default(5),
  preferredDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  preferredTime: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/).optional(),
  organizationId: z.coerce.number().int().positive().optional(),
});

const DAY_MS = 24 * 60 * 60 * 1000;

const timeBucket = (time) => (time < '12:00' ? 'MORNING' : time < '17:00' ? 'AFTERNOON' : 'EVENING');
const toMinutes = (time) => {
  const [hours, minutes] = time.split(':').map(Number);
  return hours * 60 + minutes;
};
const round2 = (n) => Math.round(n * 100) / 100;

exports.getRecommendedSlots = async (req, res) => {
  const parsed = querySchema.safeParse(req.query);
  if (!parsed.success) {
    return res.status(400).json({
      message: 'Validation failed',
      errors: parsed.error.issues.map((issue) => ({
        path: issue.path.join('.'),
        message: issue.message,
      })),
    });
  }

  const { limit, preferredDate, preferredTime, organizationId } = parsed.data;

  try {
    const bookings = await prisma.booking.findMany({
      where: { userId: req.user.userId, status: { not: 'CANCELLED' } },
      include: { slot: { select: { startTime: true } } },
    });

    const bucketCounts = { MORNING: 0, AFTERNOON: 0, EVENING: 0 };
    for (const booking of bookings) {
      bucketCounts[timeBucket(booking.slot.startTime)] += 1;
    }
    let preferredTimeBucket = null;
    let topCount = 0;
    for (const bucket of ['MORNING', 'AFTERNOON', 'EVENING']) {
      if (bucketCounts[bucket] > topCount) {
        topCount = bucketCounts[bucket];
        preferredTimeBucket = bucket;
      }
    }

    const todayDate = new Date(`${new Date().toISOString().slice(0, 10)}T00:00:00.000Z`);
    const where = { status: 'AVAILABLE', date: { gte: todayDate } };
    if (organizationId) where.organizationId = organizationId;

    const slots = await prisma.appointmentSlot.findMany({
      where,
      orderBy: [{ date: 'asc' }, { startTime: 'asc' }],
      include: {
        organization: { select: { id: true, name: true, category: true, city: true, address: true } },
      },
    });

    const availableByDate = {};
    for (const slot of slots) {
      const dateStr = slot.date.toISOString().slice(0, 10);
      availableByDate[dateStr] = (availableByDate[dateStr] || 0) + 1;
    }
    const totalAvailable = slots.length;

    const recommendations = slots.map((slot, index) => {
      const slotDate = slot.date.toISOString().slice(0, 10);
      const daysAway = Math.max(0, Math.floor((slot.date.getTime() - todayDate.getTime()) / DAY_MS));

      const recencyScore = 15 / (1 + daysAway) + (index === 0 ? 10 : 0);
      const bucketBonus =
        preferredTimeBucket && timeBucket(slot.startTime) === preferredTimeBucket ? 30 : 0;
      const lessBusyBonus = totalAvailable > 0 ? 15 * (availableByDate[slotDate] / totalAvailable) : 0;

      let dateBonus = 0;
      if (preferredDate) {
        const diffDays = Math.abs(
          (Date.parse(`${slotDate}T00:00:00.000Z`) - Date.parse(`${preferredDate}T00:00:00.000Z`)) / DAY_MS
        );
        dateBonus = Math.max(0, 15 - diffDays);
      }

      let timeBonus = 0;
      if (preferredTime) {
        const diffMinutes = Math.abs(toMinutes(slot.startTime) - toMinutes(preferredTime));
        timeBonus = Math.max(0, 15 - diffMinutes / 10);
      }

      const score = recencyScore + bucketBonus + lessBusyBonus + dateBonus + timeBonus;

      let reason = 'Available soon';
      if (bucketBonus > 0) {
        reason = `Matches your usual ${preferredTimeBucket.toLowerCase()} preference`;
      } else if (index === 0) {
        reason = 'Earliest available';
      } else if (timeBonus > 0 && timeBonus >= dateBonus && timeBonus >= lessBusyBonus && timeBonus > recencyScore) {
        reason = 'Near your preferred time';
      } else if (dateBonus > 0 && dateBonus >= lessBusyBonus && dateBonus > recencyScore) {
        reason = slotDate === preferredDate ? 'Matches your preferred date' : 'Near your preferred date';
      } else if (lessBusyBonus > recencyScore) {
        reason = 'Less busy day';
      }

      return {
        id: slot.id,
        date: slot.date.toISOString(),
        startTime: slot.startTime,
        endTime: slot.endTime,
        status: slot.status,
        mode: slot.mode,
        serviceName: slot.serviceName,
        price: slot.price,
        organization: slot.organization,
        score: round2(score),
        reason,
      };
    });

    recommendations.sort(
      (a, b) => b.score - a.score || a.date.localeCompare(b.date) || a.startTime.localeCompare(b.startTime)
    );

    res.status(200).json({
      preferredTimeBucket,
      recommendations: recommendations.slice(0, limit),
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Server error' });
  }
};
