require('dotenv').config();
const bcrypt = require('bcrypt');
const prisma = require('./db');

(async () => {
  const password = await bcrypt.hash('admin123', 10);
  const admin = await prisma.user.upsert({
    where: { email: 'admin@bookmyslot.com' },
    update: { name: 'Admin', password, role: 'ADMIN', isEmailVerified: true },
    create: { name: 'Admin', email: 'admin@bookmyslot.com', password, role: 'ADMIN', isEmailVerified: true },
    select: { id: true, email: true, role: true },
  });
  console.log('Admin seeded:', admin);
})()
  .catch((err) => {
    console.error('Seed failed:', err);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
