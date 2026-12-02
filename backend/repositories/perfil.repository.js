'use strict';

const pool = require('../db');

async function findById(id_usuario) {
  const r = await pool.query(
    `SELECT u.id_usuario, u.nombre, u.apellido, u.correo,
            u.telefono, u.foto_url, u.estado, r.nombre_rol AS rol
     FROM usuarios u
     JOIN roles r ON r.id_rol = u.id_rol
     WHERE u.id_usuario = $1`,
    [id_usuario]
  );
  return r.rows[0] || null;
}

async function actualizar(id_usuario, { nombre, apellido, telefono, foto_url }) {
  const campos = [];
  const params = [];

  if (nombre !== undefined) {
    params.push(nombre);
    campos.push(`nombre = $${params.length}`);
  }
  if (apellido !== undefined) {
    params.push(apellido);
    campos.push(`apellido = $${params.length}`);
  }
  if (telefono !== undefined) {
    params.push(telefono);
    campos.push(`telefono = $${params.length}`);
  }
  if (foto_url !== undefined) {
    params.push(foto_url);
    campos.push(`foto_url = $${params.length}`);
  }

  if (campos.length === 0) return;
  params.push(id_usuario);
  await pool.query(
    `UPDATE usuarios SET ${campos.join(', ')} WHERE id_usuario = $${params.length}`,
    params
  );
}

module.exports = { findById, actualizar };
