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

async function sendEmail({ to, name, subject, text }) {
  if (!process.env.BREVO_API_KEY) {
    throw new Error('BREVO_API_KEY is missing. Add it to .env to send emails.');
  }

  const res = await fetch(BREVO_API_URL, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'api-key': process.env.BREVO_API_KEY,
    },
    body: JSON.stringify({
      sender: { name: 'BookMySlot', email: process.env.EMAIL_FROM },
      to: [{ email: to, ...(name ? { name } : {}) }],
      subject,
      textContent: text,
    }),
  });

  if (!res.ok) {
    const details = await res.text();
    throw new Error(`Brevo email send failed (${res.status}): ${details}`);
  }
}

exports.sendOtpEmail = async (toEmail, otpCode, purpose = 'VERIFY_EMAIL') => {
  const template = messages[purpose] || messages.VERIFY_EMAIL;
  await sendEmail({
    to: toEmail,
    subject: template.subject,
    text: template.text(otpCode),
  });
};

const greeting = (name) => (name ? `Hi ${name},` : 'Hi there,');

const serviceDetails = (serviceName, price) => {
  const lines = [];
  if (serviceName) lines.push(`Service: ${serviceName}`);
  if (price === 0) lines.push('Price: Free');
  else if (price > 0) lines.push(`Price: ₹${price}`);
  return lines;
};

exports.sendBookingConfirmationEmail = async ({
  to,
  name,
  organizationName,
  address,
  date,
  startTime,
  endTime,
  mode,
  serviceName,
  price,
}) => {
  const business = organizationName || 'BookMySlot';
  const modeDetails =
    mode === 'ONLINE'
      ? 'Online Video Session — your private meeting link unlocks 5 minutes before the appointment inside BookMySlot'
      : `Address: ${address || 'See your booking in the app'}\nShow your QR ticket in the app`;

  const text = [
    greeting(name),
    '',
    `Your booking with ${business} is confirmed.`,
    '',
    `Date: ${date}`,
    `Time: ${startTime} - ${endTime}`,
    ...serviceDetails(serviceName, price),
    `Business: ${business}`,
    '',
    modeDetails,
    '',
    'BookMySlot',
  ].join('\n');

  await sendEmail({
    to,
    name,
    subject: `Booking Confirmed — ${business} (${date} at ${startTime})`,
    text,
  });
};

exports.sendBookingCancellationEmail = async ({
  to,
  name,
  organizationName,
  date,
  startTime,
  endTime,
}) => {
  const business = organizationName || 'BookMySlot';
  const text = [
    greeting(name),
    '',
    `Your booking with ${business} has been cancelled and the slot has been released.`,
    '',
    `Date: ${date}`,
    `Time: ${startTime} - ${endTime}`,
    `Business: ${business}`,
    '',
    'BookMySlot',
  ].join('\n');

  await sendEmail({
    to,
    name,
    subject: `Booking Cancelled — ${business} (${date} at ${startTime})`,
    text,
  });
};

exports.sendOrgNewBookingAlertEmail = async ({
  to,
  organizationName,
  customerName,
  customerEmail,
  date,
  startTime,
  endTime,
  mode,
  serviceName,
  price,
}) => {
  const business = organizationName || 'BookMySlot';
  const modeLabel = mode === 'ONLINE' ? 'Online video session' : 'In person';

  const text = [
    `Hi ${business},`,
    '',
    'You have a new booking.',
    '',
    `Customer: ${customerName || 'Customer'} (${customerEmail})`,
    `Date: ${date}`,
    `Time: ${startTime} - ${endTime}`,
    ...serviceDetails(serviceName, price),
    `Mode: ${modeLabel}`,
    '',
    'BookMySlot',
  ].join('\n');

  await sendEmail({
    to,
    subject: `New booking — ${business} (${date} at ${startTime})`,
    text,
  });
};

exports.sendOrgCancellationAlertEmail = async ({
  to,
  organizationName,
  customerName,
  customerEmail,
  date,
  startTime,
  endTime,
}) => {
  const business = organizationName || 'BookMySlot';

  const text = [
    `Hi ${business},`,
    '',
    'A booking has been cancelled and the slot is available again.',
    '',
    `Customer: ${customerName || 'Customer'} (${customerEmail})`,
    `Date: ${date}`,
    `Time: ${startTime} - ${endTime}`,
    '',
    'BookMySlot',
  ].join('\n');

  await sendEmail({
    to,
    subject: `Booking cancelled — ${business} (${date} at ${startTime})`,
    text,
  });
};

exports.sendBookingRescheduledEmail = async ({
  to,
  name,
  organizationName,
  oldDate,
  oldStartTime,
  newDate,
  newStartTime,
  newEndTime,
  mode,
  address,
  serviceName,
  price,
}) => {
  const business = organizationName || 'BookMySlot';
  const modeDetails =
    mode === 'ONLINE'
      ? 'Online Video Session — your private meeting link unlocks 5 minutes before the appointment inside BookMySlot'
      : `Address: ${address || 'See your booking in the app'}\nShow your QR ticket in the app`;

  const text = [
    greeting(name),
    '',
    `Your booking with ${business} has been rescheduled.`,
    '',
    `Previous: ${oldDate} at ${oldStartTime}`,
    `New: ${newDate} at ${newStartTime} - ${newEndTime}`,
    ...serviceDetails(serviceName, price),
    `Business: ${business}`,
    '',
    modeDetails,
    '',
    'BookMySlot',
  ].join('\n');

  await sendEmail({
    to,
    name,
    subject: `Booking Rescheduled — ${business} (${newDate} at ${newStartTime})`,
    text,
  });
};

exports.sendOrgRescheduleAlertEmail = async ({
  to,
  organizationName,
  customerName,
  customerEmail,
  oldDate,
  oldStartTime,
  newDate,
  newStartTime,
  newEndTime,
}) => {
  const business = organizationName || 'BookMySlot';

  const text = [
    `Hi ${business},`,
    '',
    'A booking has been rescheduled.',
    '',
    `Customer: ${customerName || 'Customer'} (${customerEmail})`,
    `Previous: ${oldDate} at ${oldStartTime}`,
    `New: ${newDate} at ${newStartTime} - ${newEndTime}`,
    '',
    'BookMySlot',
  ].join('\n');

  await sendEmail({
    to,
    subject: `Booking rescheduled — ${business} (${newDate} at ${newStartTime})`,
    text,
  });
};
