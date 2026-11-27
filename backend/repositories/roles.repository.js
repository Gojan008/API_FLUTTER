'use strict';

const pool = require('../db');

async function listar() {
  const r = await pool.query(
    'SELECT id_rol, nombre_rol, estado FROM roles ORDER BY id_rol'
  );
  return r.rows;
}

// Rol con su matriz de permisos actual
async function findById(id_rol) {
  const rol = await pool.query(
    'SELECT id_rol, nombre_rol, estado FROM roles WHERE id_rol=$1',
    [id_rol]
  );
  if (!rol.rows[0]) return null;

  const permisos = await pool.query(
    `SELECT p.nombre_permiso AS permiso, v.nombre_privilegio AS privilegio
     FROM roles_x_permisos rxp
     JOIN permisos    p ON p.id_permiso    = rxp.id_permiso
     JOIN privilegios v ON v.id_privilegio = rxp.id_privilegio
     WHERE rxp.id_rol = $1
     ORDER BY p.nombre_permiso, v.nombre_privilegio`,
    [id_rol]
  );
  return { ...rol.rows[0], permisos: permisos.rows };
}

// Reemplaza toda la matriz de permisos del rol (dentro de una transacción)
async function asignarPermisos(id_rol, pares) {
  // pares: [{id_permiso, id_privilegio}, ...]
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query('DELETE FROM roles_x_permisos WHERE id_rol=$1', [id_rol]);
    for (const par of pares) {
      await client.query(
        `INSERT INTO roles_x_permisos (id_rol, id_permiso, id_privilegio)
         VALUES ($1,$2,$3)
         ON CONFLICT DO NOTHING`,
        [id_rol, par.id_permiso, par.id_privilegio]
      );
    }
    await client.query('COMMIT');
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

// Todos los permisos_privilegios disponibles (para el formulario de asignación)
async function listarPermisoPrivilegios() {
  const r = await pool.query(
    `SELECT pp.id_permiso, p.nombre_permiso, pp.id_privilegio, v.nombre_privilegio
     FROM permisos_privilegios pp
     JOIN permisos    p ON p.id_permiso    = pp.id_permiso
     JOIN privilegios v ON v.id_privilegio = pp.id_privilegio
     ORDER BY p.nombre_permiso, v.nombre_privilegio`
  );
  return r.rows;
}

module.exports = { listar, findById, asignarPermisos, listarPermisoPrivilegios };
