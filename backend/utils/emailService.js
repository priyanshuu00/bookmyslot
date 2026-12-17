const BREVO_API_URL = 'https://api.brevo.com/v3/smtp/email';

exports.sendOtpEmail = async (toEmail, otpCode) => {
  if (!process.env.BREVO_API_KEY) {
    throw new Error('BREVO_API_KEY is missing. Add it to .env to send verification emails.');
  }

  const res = await fetch(BREVO_API_URL, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'api-key': process.env.BREVO_API_KEY,
    },
    body: JSON.stringify({
      sender: { name: 'BookMySlot', email: process.env.EMAIL_FROM },
      to: [{ email: toEmail }],
      subject: 'Your BookMySlot verification code',
      textContent: `Your BookMySlot verification code is ${otpCode}. It expires in 10 minutes.`,
    }),
  });

  if (!res.ok) {
    const details = await res.text();
    throw new Error(`Brevo email send failed (${res.status}): ${details}`);
  }
};
