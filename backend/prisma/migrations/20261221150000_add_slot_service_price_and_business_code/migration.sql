-- AlterTable
ALTER TABLE "AppointmentSlot" ADD COLUMN     "serviceName" TEXT,
ADD COLUMN     "price" INTEGER;

-- AlterTable
ALTER TABLE "Organization" ADD COLUMN     "businessCode" TEXT;

-- CreateIndex
CREATE UNIQUE INDEX "Organization_businessCode_key" ON "Organization"("businessCode");
