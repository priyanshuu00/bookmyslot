const crypto = require('crypto');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const { z } = require('zod');
const prisma = require('../db');
const emailService = require('../utils/emailService');

const registerSchema = z.object({
  name: z.string().trim().min(2),
  email: z.string().trim().toLowerCase().email(),
  password: z.string().min(6),
});

const loginSchema = z.object({
  email: z.string().trim().toLowerCase().email(),
  password: z.string().min(1),
});

const verifyEmailSchema = z.object({
  email: z.string().trim().toLowerCase().email(),
  code: z.string().regex(/^\d{6}$/, 'Code must be 6 digits'),
});

const resendOtpSchema = z.object({
  email: z.string().trim().toLowerCase().email(),
});

const forgotPasswordSchema = z.object({
  email: z.string().trim().toLowerCase().email(),
});

const resetPasswordSchema = z.object({
  email: z.string().trim().toLowerCase().email(),
  code: z.string().regex(/^\d{6}$/, 'Code must be 6 digits'),
  newPassword: z.string().min(6),
});

const preferencesSchema = z.object({
  emailNotifications: z.boolean(),
});

const updateProfileSchema = z.object({
  name: z.string().trim().min(2, 'Name must be at least 2 characters').max(80),
});

const changePasswordSchema = z.object({
  currentPassword: z.string().min(1, 'Current password is required'),
  newPassword: z.string().min(6, 'New password must be at least 6 characters'),
});

const publicUser = {
  id: true,
  name: true,
  email: true,
  role: true,
  emailNotifications: true,
  createdAt: true,
};

const selfSelect = {
  ...publicUser,
  organization: { select: { id: true, name: true, category: true, city: true } },
};

function signToken(user) {
  return jwt.sign({ userId: user.id, role: user.role }, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
  });
}

function validationError(res, parsed) {
  return res.status(400).json({
    message: 'Validation failed',
    errors: parsed.error.issues.map((issue) => ({
      path: issue.path.join('.'),
      message: issue.message,
    })),
  });
}

const hashOtp = (code) => crypto.createHash('sha256').update(code).digest('hex');

async function createAndSendOtp(email, purpose = 'VERIFY_EMAIL') {
  const otpCode = String(crypto.randomInt(100000, 1000000));
  const codeHash = hashOtp(otpCode);
  const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

  await prisma.otpCode.deleteMany({ where: { email, purpose } });
  const record = await prisma.otpCode.create({
    data: { email, codeHash, purpose, expiresAt },
  });

  try {
    await emailService.sendOtpEmail(email, otpCode, purpose);
  } catch (err) {
    await prisma.otpCode.delete({ where: { id: record.id } });
    throw err;
  }
}

exports.register = async (req, res) => {
  const parsed = registerSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  const { name, email, password } = parsed.data;

  try {
    const existing = await prisma.user.findUnique({ where: { email } });
    if (existing && existing.isEmailVerified) {
      return res.status(409).json({ message: 'Email already registered' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);

    if (existing) {
      await prisma.user.update({ where: { id: existing.id }, data: { name, password: hashedPassword } });
    } else {
      await prisma.user.create({
        data: { name, email, password: hashedPassword, role: 'USER', isEmailVerified: false },
      });
    }

    try {
      await createAndSendOtp(email);
    } catch (err) {
      console.error('Email send failed:', err.message);
      return res.status(500).json({ message: 'Failed to send verification email' });
    }

    res.status(201).json({ requiresVerification: true, email, message: 'Verification code sent to your email' });
  } catch (err) {
    if (err.code === 'P2002') {
      return res.status(409).json({ message: 'Email already registered' });
    }
    console.error(err);
    res.status(500).json({ message: 'Server error' });
  }
};

exports.login = async (req, res) => {
  const parsed = loginSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  const { email, password } = parsed.data;

  try {
    const user = await prisma.user.findUnique({
      where: { email },
      include: { organization: { select: { id: true, name: true, category: true, city: true } } },
    });
    if (!user || !(await bcrypt.compare(password, user.password))) {
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    if (!user.isEmailVerified) {
      return res.status(403).json({
        message: 'Please verify your email first',
        requiresVerification: true,
        email: user.email,
      });
    }

    const { password: _password, isEmailVerified: _verified, ...safeUser } = user;
    res.status(200).json({ token: signToken(safeUser), user: safeUser });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.verifyEmail = async (req, res) => {
  const parsed = verifyEmailSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  const { email, code } = parsed.data;

  try {
    const otp = await prisma.otpCode.findFirst({
      where: { email, purpose: 'VERIFY_EMAIL' },
      orderBy: { createdAt: 'desc' },
    });

    if (!otp || otp.expiresAt < new Date()) {
      return res.status(400).json({ message: 'Verification code is invalid or has expired' });
    }
    if (otp.attempts >= 5) {
      return res.status(400).json({ message: 'Too many failed attempts. Please request a new code' });
    }

    const inputHash = crypto.createHash('sha256').update(code).digest();
    const storedHash = Buffer.from(otp.codeHash, 'hex');
    const matches =
      storedHash.length === inputHash.length && crypto.timingSafeEqual(inputHash, storedHash);

    if (!matches) {
      await prisma.otpCode.update({ where: { id: otp.id }, data: { attempts: { increment: 1 } } });
      return res.status(400).json({ message: 'Invalid verification code' });
    }

    const existingUser = await prisma.user.findUnique({ where: { email } });
    if (!existingUser) {
      return res.status(400).json({ message: 'No account found for this email' });
    }

    const [user] = await prisma.$transaction([
      prisma.user.update({ where: { email }, data: { isEmailVerified: true }, select: publicUser }),
      prisma.otpCode.deleteMany({ where: { email } }),
    ]);

    res.status(200).json({ token: signToken(user), user });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Server error' });
  }
};

exports.resendOtp = async (req, res) => {
  const parsed = resendOtpSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  const { email } = parsed.data;

  try {
    const user = await prisma.user.findUnique({ where: { email } });
    if (!user || user.isEmailVerified) {
      return res.status(400).json({ message: 'No unverified account found for this email' });
    }

    const latestOtp = await prisma.otpCode.findFirst({
      where: { email, purpose: 'VERIFY_EMAIL' },
      orderBy: { createdAt: 'desc' },
    });

    if (latestOtp) {
      const elapsedMs = Date.now() - latestOtp.createdAt.getTime();
      if (elapsedMs < 60 * 1000) {
        const retryAfterSeconds = Math.ceil((60 * 1000 - elapsedMs) / 1000);
        return res.status(429).json({
          message: 'Please wait before requesting another code',
          retryAfterSeconds,
        });
      }
    }

    try {
      await createAndSendOtp(email);
    } catch (err) {
      console.error('Email send failed:', err.message);
      return res.status(500).json({ message: 'Failed to send verification email' });
    }

    res.status(200).json({ message: 'Verification code resent' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Server error' });
  }
};

exports.forgotPassword = async (req, res) => {
  const parsed = forgotPasswordSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  const { email } = parsed.data;
  const genericMessage = 'If an account exists with that email, a reset code has been sent.';

  try {
    const user = await prisma.user.findUnique({ where: { email } });
    if (!user) {
      return res.status(200).json({ message: genericMessage });
    }

    const latestOtp = await prisma.otpCode.findFirst({
      where: { email, purpose: 'RESET_PASSWORD' },
      orderBy: { createdAt: 'desc' },
    });

    if (latestOtp) {
      const elapsedMs = Date.now() - latestOtp.createdAt.getTime();
      if (elapsedMs < 60 * 1000) {
        const retryAfterSeconds = Math.ceil((60 * 1000 - elapsedMs) / 1000);
        return res.status(429).json({
          message: 'Please wait before requesting another code',
          retryAfterSeconds,
        });
      }
    }

    try {
      await createAndSendOtp(email, 'RESET_PASSWORD');
    } catch (err) {
      console.error('Email send failed:', err.message);
      return res.status(500).json({ message: 'Failed to send reset email' });
    }

    res.status(200).json({ message: genericMessage });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Server error' });
  }
};

exports.resetPassword = async (req, res) => {
  const parsed = resetPasswordSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  const { email, code, newPassword } = parsed.data;

  try {
    const otp = await prisma.otpCode.findFirst({
      where: { email, purpose: 'RESET_PASSWORD' },
      orderBy: { createdAt: 'desc' },
    });

    if (!otp || otp.expiresAt < new Date()) {
      return res.status(400).json({ message: 'Reset code is invalid or has expired' });
    }
    if (otp.attempts >= 5) {
      return res.status(400).json({ message: 'Too many failed attempts. Please request a new code' });
    }

    const inputHash = crypto.createHash('sha256').update(code).digest();
    const storedHash = Buffer.from(otp.codeHash, 'hex');
    const matches =
      storedHash.length === inputHash.length && crypto.timingSafeEqual(inputHash, storedHash);

    if (!matches) {
      await prisma.otpCode.update({ where: { id: otp.id }, data: { attempts: { increment: 1 } } });
      return res.status(400).json({ message: 'Invalid reset code' });
    }

    const existingUser = await prisma.user.findUnique({ where: { email } });
    if (!existingUser) {
      return res.status(400).json({ message: 'No account found for this email' });
    }

    const hashedPassword = await bcrypt.hash(newPassword, 10);
    await prisma.$transaction([
      prisma.user.update({
        where: { email },
        data: { password: hashedPassword, isEmailVerified: true },
      }),
      prisma.otpCode.deleteMany({ where: { email, purpose: 'RESET_PASSWORD' } }),
    ]);

    res.status(200).json({ message: 'Password reset successful. Please sign in.' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Server error' });
  }
};

exports.getMe = async (req, res) => {
  try {
    const user = await prisma.user.findUnique({
      where: { id: req.user.userId },
      select: selfSelect,
    });
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }
    res.status(200).json(user);
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.updateProfile = async (req, res) => {
  const parsed = updateProfileSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  try {
    const user = await prisma.user.update({
      where: { id: req.user.userId },
      data: { name: parsed.data.name },
      select: selfSelect,
    });
    res.status(200).json({ message: 'Profile updated', user });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};

exports.changePassword = async (req, res) => {
  const parsed = changePasswordSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  const { currentPassword, newPassword } = parsed.data;
  if (newPassword === currentPassword) {
    return res.status(400).json({ message: 'New password must be different from current password' });
  }

  try {
    const user = await prisma.user.findUnique({
      where: { id: req.user.userId },
      select: { id: true, password: true },
    });
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    const matches = await bcrypt.compare(currentPassword, user.password);
    if (!matches) {
      return res.status(401).json({ message: 'Current password is incorrect' });
    }

    const hashedPassword = await bcrypt.hash(newPassword, 10);
    await prisma.user.update({
      where: { id: user.id },
      data: { password: hashedPassword },
    });

    res.status(200).json({ message: 'Password updated successfully' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Server error' });
  }
};

exports.updatePreferences = async (req, res) => {
  const parsed = preferencesSchema.safeParse(req.body);
  if (!parsed.success) return validationError(res, parsed);

  try {
    const user = await prisma.user.update({
      where: { id: req.user.userId },
      data: { emailNotifications: parsed.data.emailNotifications },
      select: publicUser,
    });
    res.status(200).json({ message: 'Preferences updated', user });
  } catch (err) {
    res.status(500).json({ message: 'Server error' });
  }
};
