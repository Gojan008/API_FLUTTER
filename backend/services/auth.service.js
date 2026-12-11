'use strict';

const bcrypt = require('bcryptjs');
const crypto = require('crypto');
const jwt    = require('jsonwebtoken');
const repo   = require('../repositories/auth.repository');
const mailer = require('./mailer');

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const PASSWORD_RE = /^(?=.*[A-Za-z])(?=.*\d).{8,}$/;
const VENTANA_MS = 15 * 60 * 1000;
const MAX_SOLICITUDES = 30;
const MAX_FALLOS_TOKEN = 5;

// Estado en memoria (se resetea al reiniciar el servidor)
const solicitudesPorCorreo = new Map();
const fallosTokenPorCorreo = new Map();

function normalizarCorreo(correo) {
  return String(correo || '').toLowerCase().trim();
}

function hashCodigo(codigo) {
  return crypto.createHash('sha256').update(String(codigo)).digest('hex');
}

function validarFormatoCorreo(correo) {
  if (!EMAIL_RE.test(correo)) {
    const err = new Error('Ingresa un correo válido');
    err.status = 400;
    throw err;
  }
}

function validarReglaContrasenia(clave) {
  if (typeof clave !== 'string' || !PASSWORD_RE.test(clave)) {
    const err = new Error(
      'La contraseña debe tener al menos 8 caracteres, una letra y un número.'
    );
    err.status = 400;
    throw err;
  }
}

// Helper: redondea números a 2 decimales (evita errores de coma flotante)
function round2(n) {
  return Math.round(Number(n) * 100) / 100;
}

/**
- Valida las credenciales y devuelve el token JWT
- junto con los datos del usuario (sin contrasenia).
 */
async function login(correo, contrasenia) {
  if (!correo || !contrasenia) {
    const err = new Error('Correo y contraseña son obligatorios.');
    err.status = 400;
    throw err;
  }

  const usuario = await repo.findUserByEmail(correo);
  if (!usuario) {
    const err = new Error('Credenciales incorrectas.');
    err.status = 401;
    throw err;
  }

  if (!usuario.estado) {
    const err = new Error('Usuario inactivo. Contacte al administrador.');
    err.status = 401;
    throw err;
  }

  const passwordOk = await bcrypt.compare(contrasenia, usuario.contrasenia);
  if (!passwordOk) {
    const err = new Error('Credenciales incorrectas.');
    err.status = 401;
    throw err;
  }

  // Payload del token: id, nombre, apellido, rol y permisos para el menú
  const payload = {
    id_usuario: usuario.id_usuario,
    nombre:     usuario.nombre,
    apellido:   usuario.apellido,
    rol:        usuario.rol,
    permisos:   usuario.permisos,
  };

  const token = jwt.sign(payload, process.env.JWT_SECRET, { expiresIn: '8h' });

  // Respuesta pública (sin contrasenia)
  const { contrasenia: _pw, ...datos } = usuario;
  return { token, usuario: datos };
}

/**
- Devuelve los datos actualizados del usuario autenticado.
 */
async function me(id_usuario) {
  const usuario = await repo.findUserById(id_usuario);
  if (!usuario) {
    const err = new Error('Usuario no encontrado.');
    err.status = 404;
    throw err;
  }
  return usuario;
}

/**
- Solicitud de recuperación de contraseña.
- Respuesta uniforme 200 sin revelar existencia ni estado del correo.
 */
async function recuperarClave(correoRaw) {
  const correo = normalizarCorreo(correoRaw);
  validarFormatoCorreo(correo);

  const ahora = Date.now();
  const prev = (solicitudesPorCorreo.get(correo) || []).filter(
    (ts) => ahora - ts < VENTANA_MS
  );
  if (prev.length >= MAX_SOLICITUDES) {
    solicitudesPorCorreo.set(correo, prev);
    const err = new Error('Demasiadas solicitudes. Intenta más tarde.');
    err.status = 429;
    throw err;
  }
  prev.push(ahora);
  solicitudesPorCorreo.set(correo, prev);

  const respuesta = {
    mensaje: 'Si el correo está registrado, te enviamos un código de 6 dígitos',
  };

  const usuario = await repo.findBasicUserByEmail(correo);
  if (!usuario) {
    console.log(`Recuperación ignorada para ${correo}: correo no registrado.`);
    return respuesta;
  }
  if (!usuario.estado) {
    console.log(`Recuperación ignorada para ${correo}: usuario inactivo.`);
    return respuesta;
  }

  const codigo = String(crypto.randomInt(0, 1000000)).padStart(6, '0');
  const codigoHash = hashCodigo(codigo);

  await repo.crearTokenRecuperacion(usuario.id_usuario, codigoHash);
  fallosTokenPorCorreo.delete(correo);

  if (mailer.isSmtpConfigured()) {
    try {
      await Promise.race([
        mailer.enviarCodigoRecuperacion(correo, codigo),
        new Promise((_, reject) =>
          setTimeout(
            () => reject(new Error('Tiempo de espera agotado al enviar correo SMTP')),
            8000
          )
        ),
      ]);
      console.log(`CODIGO RECUPERACION (ENTREGA REAL): ${codigo} para ${correo}`);
    } catch (smtpErr) {
      console.error('Error o demora enviando correo por SMTP:', smtpErr.message || smtpErr);
      console.log(`CODIGO RECUPERACION (SOLO LOGS SERVIDOR): ${codigo} para ${correo}`);
    }
  } else {
    console.log(`CODIGO RECUPERACION (SOLO LOGS SERVIDOR): ${codigo} para ${correo}`);
  }

  if (String(process.env.DEV_SHOW_TOKEN || '').trim().toLowerCase() === 'true') {
    respuesta.codigo_desarrollo = codigo;
  }
  return respuesta;
}

/**
- Valida el código de 6 dígitos sin marcarlo como usado todavía.
- Bloquea el código al 5to fallo en memoria.
 */
async function validarToken(correoRaw, codigoRaw) {
  const correo = normalizarCorreo(correoRaw);
  validarFormatoCorreo(correo);

  const codigo = String(codigoRaw || '').trim();
  const usuario = await repo.findBasicUserByEmail(correo);

  let motivoFallo = null;
  if (!/^\d{6}$/.test(codigo)) {
    motivoFallo = 'formato de código inválido';
  } else if (!usuario || !usuario.estado) {
    motivoFallo = !usuario ? 'usuario no encontrado' : 'usuario inactivo';
  } else {
    const token = await repo.findActiveToken(usuario.id_usuario);
    if (!token) {
      motivoFallo = 'sin código activo';
    } else if (!token.vigente) {
      motivoFallo = 'código expirado';
    } else if (token.codigo_hash !== hashCodigo(codigo)) {
      motivoFallo = 'código no coincide';
    }
  }

  if (motivoFallo) {
    console.log(`Validación fallida para ${correo}: ${motivoFallo}.`);
    const fallos = (fallosTokenPorCorreo.get(correo) || 0) + 1;
    fallosTokenPorCorreo.set(correo, fallos);

    if (fallos >= MAX_FALLOS_TOKEN) {
      if (usuario) {
        await repo.invalidarTokensUsuario(usuario.id_usuario);
      }
      const err = new Error(
        'Código bloqueado por intentos fallidos. Solicita uno nuevo.'
      );
      err.status = 400;
      throw err;
    }

    const err = new Error('Código incorrecto o expirado. Solicita uno nuevo.');
    err.status = 400;
    throw err;
  }

  fallosTokenPorCorreo.delete(correo);
  return {
    valido: true,
    mensaje: 'Código válido. Define tu nueva contraseña.',
  };
}

/**
- Revalida el token en transacción, actualiza la contraseña (bcrypt 10 rondas)
- y marca todos los códigos del usuario como usados.
 */
async function cambiarClave({
  correo: correoRaw,
  codigo: codigoRaw,
  nueva_contrasena,
  nuevaContrasenia,
  confirmarContrasenia,
}) {
  const correo = normalizarCorreo(correoRaw);
  validarFormatoCorreo(correo);

  const codigo = String(codigoRaw || '').trim();
  if (!/^\d{6}$/.test(codigo)) {
    const err = new Error('Código incorrecto o expirado. Solicita uno nuevo.');
    err.status = 400;
    throw err;
  }

  const claveFinal = nueva_contrasena !== undefined ? nueva_contrasena : nuevaContrasenia;
  validarReglaContrasenia(claveFinal);
  if (confirmarContrasenia !== undefined && claveFinal !== confirmarContrasenia) {
    const err = new Error('Las contraseñas no coinciden.');
    err.status = 400;
    throw err;
  }

  const usuario = await repo.findBasicUserByEmail(correo);
  if (!usuario || !usuario.estado) {
    const err = new Error('Código incorrecto o expirado. Solicita uno nuevo.');
    err.status = 400;
    throw err;
  }

  const passwordHash = await bcrypt.hash(claveFinal, 10);
  const actualizado = await repo.cambiarClaveConToken(
    usuario.id_usuario,
    hashCodigo(codigo),
    passwordHash
  );

  if (!actualizado) {
    const err = new Error('Código incorrecto o expirado. Solicita uno nuevo.');
    err.status = 400;
    throw err;
  }

  fallosTokenPorCorreo.delete(correo);
  return {
    mensaje: 'Contraseña actualizada correctamente. Inicia sesión.',
  };
}

module.exports = {
  login,
  me,
  round2,
  recuperarClave,
  validarToken,
  cambiarClave,
};