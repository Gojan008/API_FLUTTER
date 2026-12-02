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
      u.foto_url,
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
      u.foto_url,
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

/**
 * Busca datos mínimos de usuario por correo para recuperación de clave.
 */
async function findBasicUserByEmail(correo) {
  const result = await pool.query(
    'SELECT id_usuario, correo, estado FROM usuarios WHERE correo = $1',
    [correo.toLowerCase().trim()]
  );
  return result.rows[0] || null;
}

/**
 * Invalida tokens previos del usuario y crea uno nuevo con expiración de 15 minutos en SQL.
 */
async function crearTokenRecuperacion(id_usuario, codigoHash) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query(
      'UPDATE tokens_recuperacion SET usado = true WHERE id_usuario = $1 AND usado = false',
      [id_usuario]
    );
    await client.query(
      `INSERT INTO tokens_recuperacion (id_usuario, codigo_hash, expira_en)
       VALUES ($1, $2, now() + interval '15 minutes')`,
      [id_usuario, codigoHash]
    );
    await client.query('COMMIT');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

/**
 * Busca el token activo más reciente del usuario para validar sin consumirlo.
 */
async function findActiveToken(id_usuario) {
  const result = await pool.query(
    `SELECT id, codigo_hash, expira_en, (expira_en > now()) AS vigente
     FROM tokens_recuperacion
     WHERE id_usuario = $1 AND usado = false
     ORDER BY creado_en DESC, id DESC
     LIMIT 1`,
    [id_usuario]
  );
  return result.rows[0] || null;
}

/**
 * Marca todos los tokens activos de un usuario como usados.
 */
async function invalidarTokensUsuario(id_usuario) {
  await pool.query(
    'UPDATE tokens_recuperacion SET usado = true WHERE id_usuario = $1 AND usado = false',
    [id_usuario]
  );
}

/**
 * Transacción atómica para revalidar token, actualizar contraseña y marcar tokens usados.
 */
async function cambiarClaveConToken(id_usuario, codigoHash, passwordHash) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const tok = await client.query(
      `SELECT id
       FROM tokens_recuperacion
       WHERE id_usuario = $1
         AND codigo_hash = $2
         AND usado = false
         AND expira_en > now()
       FOR UPDATE`,
      [id_usuario, codigoHash]
    );
    if (tok.rows.length === 0) {
      await client.query('ROLLBACK');
      return false;
    }
    await client.query(
      'UPDATE usuarios SET contrasenia = $1 WHERE id_usuario = $2',
      [passwordHash, id_usuario]
    );
    await client.query(
      'UPDATE tokens_recuperacion SET usado = true WHERE id_usuario = $1 AND usado = false',
      [id_usuario]
    );
    await client.query('COMMIT');
    return true;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

module.exports = {
  findUserByEmail,
  findUserById,
  findBasicUserByEmail,
  crearTokenRecuperacion,
  findActiveToken,
  invalidarTokensUsuario,
  cambiarClaveConToken,
};
