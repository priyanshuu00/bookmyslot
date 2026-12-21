const prisma = require('../db');

const OFFER_TTL_MS = 15 * 60 * 1000;

// Offers a freed AVAILABLE slot to the earliest waitlisted customer for that org/date.
exports.offerSlotToNextInLine = async (slotId) => {
  return prisma.$transaction(async (tx) => {
    const slot = await tx.appointmentSlot.findUnique({ where: { id: slotId } });
    if (!slot || slot.status !== 'AVAILABLE' || !slot.organizationId) return null;

    const activeOffer = await tx.slotOffer.findFirst({
      where: { slotId, status: 'PENDING', expiresAt: { gt: new Date() } },
    });
    if (activeOffer) return activeOffer;

    const nextEntry = await tx.waitlistEntry.findFirst({
      where: {
        organizationId: slot.organizationId,
        date: slot.date,
        user: {
          slotOffers: { none: { slotId } },
          bookings: { none: { slotId, status: { in: ['CONFIRMED', 'CHECKED_IN'] } } },
        },
      },
      orderBy: { createdAt: 'asc' },
    });
    if (!nextEntry) return null;

    return tx.slotOffer.create({
      data: {
        slotId,
        userId: nextEntry.userId,
        status: 'PENDING',
        expiresAt: new Date(Date.now() + OFFER_TTL_MS),
      },
    });
  });
};

// Expires stale PENDING offers, then rolls each freed slot over to the next waitlisted customer.
exports.expireStaleOffersAndRollover = async () => {
  const now = new Date();
  const staleOffers = await prisma.slotOffer.findMany({
    where: { status: 'PENDING', expiresAt: { lte: now } },
    select: { id: true, slotId: true },
  });
  if (staleOffers.length === 0) return;

  const staleIds = staleOffers.map((offer) => offer.id);
  await prisma.slotOffer.updateMany({
    where: { id: { in: staleIds }, status: 'PENDING' },
    data: { status: 'EXPIRED' },
  });

  const slotIds = [...new Set(staleOffers.map((offer) => offer.slotId))];
  for (const slotId of slotIds) {
    try {
      await exports.offerSlotToNextInLine(slotId);
    } catch (err) {
      console.error('Waitlist rollover failed:', err.message);
    }
  }
};
