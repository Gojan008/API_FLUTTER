'use strict';

const pool = require('../db');

/**
 * Busca un usuario por correo (en minúsculas) e incluye
 * su rol y la lista de permisos asignados.
 */
async function findUserByEmail(correo) {
  const sql = `
    SELECT
      u.id_usuario,
      u.nombre,
      u.apellido,
      u.correo,
      u.contrasenia,
      u.telefono,
      u.estado,
      r.nombre_rol AS rol,
      COALESCE(
        JSON_AGG(
          JSON_BUILD_OBJECT(
            'permiso',    p.nombre_permiso,
            'privilegio', v.nombre_privilegio
          )
        ) FILTER (WHERE p.id_permiso IS NOT NULL),
        '[]'
      ) AS permisos
    FROM usuarios u
    JOIN roles r ON r.id_rol = u.id_rol
    LEFT JOIN roles_x_permisos rxp ON rxp.id_rol = u.id_rol
    LEFT JOIN permisos    p ON p.id_permiso    = rxp.id_permiso
    LEFT JOIN privilegios v ON v.id_privilegio = rxp.id_privilegio
    WHERE u.correo = $1
    GROUP BY u.id_usuario, r.nombre_rol
  `;
  const result = await pool.query(sql, [correo.toLowerCase().trim()]);
  return result.rows[0] || null;
}

/**
 * Devuelve los datos públicos de un usuario por id
 * (sin contrasenia).
 */
async function findUserById(id_usuario) {
  const sql = `
    SELECT
      u.id_usuario,
      u.nombre,
      u.apellido,
      u.correo,
      u.telefono,
      u.estado,
      r.nombre_rol AS rol,
      COALESCE(
        JSON_AGG(
          JSON_BUILD_OBJECT(
            'permiso',    p.nombre_permiso,
            'privilegio', v.nombre_privilegio
          )
        ) FILTER (WHERE p.id_permiso IS NOT NULL),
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
  const result = await pool.query(sql, [id_usuario]);
  return result.rows[0] || null;
}

module.exports = { findUserByEmail, findUserById };
