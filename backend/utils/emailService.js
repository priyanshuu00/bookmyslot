const BREVO_API_URL = 'https://api.brevo.com/v3/smtp/email';

const messages = {
  VERIFY_EMAIL: {
    subject: 'Your BookMySlot verification code',
    text: (otpCode) => `Your BookMySlot verification code is ${otpCode}. It expires in 10 minutes.`,
  },
  RESET_PASSWORD: {
    subject: 'Your BookMySlot password reset code',
    text: (otpCode) => `Your BookMySlot password reset code is ${otpCode}. It expires in 10 minutes.`,
  },
};

exports.sendOtpEmail = async (toEmail, otpCode, purpose = 'VERIFY_EMAIL') => {
  if (!process.env.BREVO_API_KEY) {
    throw new Error('BREVO_API_KEY is missing. Add it to .env to send verification emails.');
  }

  const template = messages[purpose] || messages.VERIFY_EMAIL;

  const res = await fetch(BREVO_API_URL, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'api-key': process.env.BREVO_API_KEY,
    },
    body: JSON.stringify({
      sender: { name: 'BookMySlot', email: process.env.EMAIL_FROM },
      to: [{ email: toEmail }],
      subject: template.subject,
      textContent: template.text(otpCode),
    }),
  });

  if (!res.ok) {
    const details = await res.text();
    throw new Error(`Brevo email send failed (${res.status}): ${details}`);
  }
};
