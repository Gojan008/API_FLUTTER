'use strict';

const bcrypt = require('bcryptjs');
const jwt    = require('jsonwebtoken');
const repo   = require('../repositories/auth.repository');

// Helper: redondea números a 2 decimales (evita errores de coma flotante)
function round2(n) {
  return Math.round(Number(n) * 100) / 100;
}

/**
 * Valida las credenciales y devuelve el token JWT
 * junto con los datos del usuario (sin contrasenia).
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
 * Devuelve los datos actualizados del usuario autenticado.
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

module.exports = { login, me, round2 };
