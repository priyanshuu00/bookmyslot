-- AlterTable
ALTER TABLE "Organization" ADD COLUMN     "workingHours" JSONB,
ADD COLUMN     "defaultSlotDuration" INTEGER NOT NULL DEFAULT 30,
ADD COLUMN     "advanceBookingDays" INTEGER NOT NULL DEFAULT 30,
ADD COLUMN     "cancellationCutoffHours" INTEGER NOT NULL DEFAULT 0,
ADD COLUMN     "cancellationPolicyNote" TEXT,
ADD COLUMN     "notifyOnNewBooking" BOOLEAN NOT NULL DEFAULT true,
ADD COLUMN     "notifyOnCancellation" BOOLEAN NOT NULL DEFAULT true;

-- CreateTable
CREATE TABLE "BlockedDate" (
    "id" SERIAL NOT NULL,
    "organizationId" INTEGER NOT NULL,
    "date" TEXT NOT NULL,
    "reason" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "BlockedDate_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "BlockedDate_organizationId_date_idx" ON "BlockedDate"("organizationId", "date");

-- CreateIndex
CREATE UNIQUE INDEX "BlockedDate_organizationId_date_key" ON "BlockedDate"("organizationId", "date");

-- AddForeignKey
ALTER TABLE "BlockedDate" ADD CONSTRAINT "BlockedDate_organizationId_fkey" FOREIGN KEY ("organizationId") REFERENCES "Organization"("id") ON DELETE CASCADE ON UPDATE CASCADE;
