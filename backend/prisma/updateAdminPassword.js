require('dotenv').config();
const bcrypt = require('bcrypt');
const prisma = require('../db');

const email = process.env.ADMIN_EMAIL || 'admin@bookmyslot.com';
const newPassword = process.env.NEW_ADMIN_PASSWORD;

if (!newPassword || newPassword.length < 8) {
  console.error('NEW_ADMIN_PASSWORD must be set and at least 8 characters long.');
  process.exit(1);
}

(async () => {
  const hashedPassword = await bcrypt.hash(newPassword, 10);
  const result = await prisma.user.updateMany({
    where: { email, role: 'ADMIN' },
    data: { password: hashedPassword },
  });

  if (result.count === 0) {
    console.error(`No admin user found for ${email}.`);
    process.exit(1);
  }

  console.log(`Password updated for admin ${email}.`);
})()
  .catch((err) => {
    console.error('Update failed:', err);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
