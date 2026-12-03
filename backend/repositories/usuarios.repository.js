'use strict';

const pool = require('../db');

// Lista usuarios con búsqueda y filtro por estado
async function listar({ busqueda = '', estado }) {
  const params = [];
  let where = 'WHERE 1=1';

  if (busqueda) {
    params.push(`%${busqueda}%`);
    where += ` AND (u.nombre ILIKE $${params.length}
               OR u.apellido ILIKE $${params.length}
               OR u.correo   ILIKE $${params.length})`;
  }
  if (estado !== undefined && estado !== '') {
    params.push(estado);
    where += ` AND u.estado = $${params.length}`;
  }

  const sql = `
    SELECT u.id_usuario, u.nombre, u.apellido, u.correo,
           u.telefono, u.estado, r.nombre_rol AS rol
    FROM usuarios u
    JOIN roles r ON r.id_rol = u.id_rol
    ${where}
    ORDER BY u.id_usuario
  `;
  const r = await pool.query(sql, params);
  return r.rows;
}

// Detalle completo de un usuario (sin contraseña) con permisos
async function findById(id_usuario) {
  const sql = `
    SELECT u.id_usuario, u.nombre, u.apellido, u.correo,
           u.telefono, u.estado, r.nombre_rol AS rol,
           COALESCE(
             JSON_AGG(JSON_BUILD_OBJECT(
               'permiso',    p.nombre_permiso,
               'privilegio', v.nombre_privilegio
             )) FILTER (WHERE p.id_permiso IS NOT NULL),
             '[]'
           ) AS permisos
    FROM usuarios u
    JOIN roles r ON r.id_rol = u.id_rol
    LEFT JOIN roles_x_permisos rxp ON rxp.id_rol = u.id_rol
    LEFT JOIN permisos    p ON p.id_permiso    = rxp.id_permiso
    LEFT JOIN privilegios v ON v.id_privilegio = rxp.id_privilegio
    WHERE u.id_usuario = $1
    GROUP BY u.id_usuario, r.nombre_rol
  `;
  const r = await pool.query(sql, [id_usuario]);
  return r.rows[0] || null;
}

// Busca por correo (para validar unicidad)
async function findByCorreo(correo) {
  const r = await pool.query(
    'SELECT id_usuario FROM usuarios WHERE correo = $1',
    [correo.toLowerCase().trim()]
  );
  return r.rows[0] || null;
}

async function crear({ id_rol, nombre, apellido, correo, telefono, contrasenia }) {
  const r = await pool.query(
    `INSERT INTO usuarios (id_rol, nombre, apellido, correo, telefono, contrasenia)
     VALUES ($1,$2,$3,$4,$5,$6) RETURNING id_usuario`,
    [id_rol, nombre, apellido, correo.toLowerCase().trim(), telefono || null, contrasenia]
  );
  return r.rows[0].id_usuario;
}

async function editar(id_usuario, { id_rol, nombre, apellido, correo, telefono, contrasenia }) {
  const campos = [];
  const params = [];

  if (id_rol    !== undefined) { params.push(id_rol);                            campos.push(`id_rol=$${params.length}`); }
  if (nombre    !== undefined) { params.push(nombre);                            campos.push(`nombre=$${params.length}`); }
  if (apellido  !== undefined) { params.push(apellido);                          campos.push(`apellido=$${params.length}`); }
  if (correo    !== undefined) { params.push(correo.toLowerCase().trim());       campos.push(`correo=$${params.length}`); }
  if (telefono  !== undefined) { params.push(telefono);                          campos.push(`telefono=$${params.length}`); }
  if (contrasenia !== undefined) { params.push(contrasenia);                     campos.push(`contrasenia=$${params.length}`); }

  if (campos.length === 0) return;
  params.push(id_usuario);
  await pool.query(
    `UPDATE usuarios SET ${campos.join(',')} WHERE id_usuario=$${params.length}`,
    params
  );
}

async function cambiarEstado(id_usuario, estado) {
  await pool.query(
    'UPDATE usuarios SET estado=$1 WHERE id_usuario=$2',
    [estado, id_usuario]
  );
}

async function eliminar(id_usuario) {
  try {
    await pool.query(
      'DELETE FROM usuarios WHERE id_usuario=$1',
      [id_usuario],
    );
  } catch (err) {
    if (err.code === '23503') {
      const error = new Error('No se puede eliminar: el usuario tiene registros asociados.');
      error.status = 409;
      throw error;
    }
    throw err;
  }
}

module.exports = { listar, findById, findByCorreo, crear, editar, cambiarEstado, eliminar };
