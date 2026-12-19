-- CreateEnum
CREATE TYPE "SlotMode" AS ENUM ('IN_PERSON', 'ONLINE');

-- AlterTable
ALTER TABLE "AppointmentSlot" ADD COLUMN     "mode" "SlotMode" NOT NULL DEFAULT 'IN_PERSON';

-- AlterTable
ALTER TABLE "Booking" ADD COLUMN     "meetingUrl" TEXT;
