'use strict';

const nodemailer = require('nodemailer');

/**
- Verifica si las variables mínimas de SMTP están configuradas.
 */
function isSmtpConfigured() {
  return Boolean(
    process.env.SMTP_HOST &&
      process.env.SMTP_USER &&
      process.env.SMTP_PASS &&
      process.env.MAIL_FROM
  );
}

/**
- Crea el transportador de Nodemailer usando variables de entorno.
 */
function createTransporter() {
  const port = Number(process.env.SMTP_PORT || 587);
  const secure = process.env.SMTP_SECURE === 'true' || port === 465;

  return nodemailer.createTransport({
    host: process.env.SMTP_HOST,
    port,
    secure,
    connectionTimeout: 8000,
    greetingTimeout: 8000,
    socketTimeout: 10000,
    auth: {
      user: process.env.SMTP_USER,
      pass: process.env.SMTP_PASS,
    },
  });
}

/**
- Envía el código de recuperación de 6 dígitos al correo registrado.
 */
async function enviarCodigoRecuperacion(destinatario, codigo) {
  const transporter = createTransporter();
  const asunto = 'Código de recuperación de contraseña — Fresas del Oriente';
  const texto =
    `Tu código de 6 dígitos es: ${codigo}. Expira en 15 minutos. ` +
    'Si no solicitaste este código, ignora este mensaje. ' +
    'Nunca compartas este código con nadie.';

  const html = `
    <div style="font-family: Arial, sans-serif; color: #1E293B; max-width: 480px; margin: 0 auto;">
      <h2 style="color: #D86B75;">Fresas del Oriente</h2>
      <p>Tu código de 6 dígitos es:</p>
      <p style="font-size: 28px; font-weight: bold; letter-spacing: 6px; color: #1E293B; margin: 16px 0;">
        ${codigo}
      </p>
      <p>Expira en 15 minutos. Si no solicitaste este código, ignora este mensaje.</p>
      <p style="font-size: 12px; color: #64748B;">Nunca compartas este código con nadie.</p>
    </div>
  `;

  await transporter.sendMail({
    from: process.env.MAIL_FROM,
    to: destinatario,
    subject: asunto,
    text: texto,
    html,
  });
}

module.exports = {
  isSmtpConfigured,
  enviarCodigoRecuperacion,
};