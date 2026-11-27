'use strict';

/**
 * Siembra el usuario administrador inicial.
 * Uso: node scripts/seed_admin.js
 * Lee ADMIN_EMAIL y ADMIN_PASSWORD desde .env.
 * Si el correo ya existe, no hace nada (idempotente).
 */

require('dotenv').config({ path: require('path').join(__dirname, '..', '.env') });
const { Pool }   = require('pg');
const bcrypt     = require('bcryptjs');

const pool = new Pool({ connectionString: process.env.DATABASE_URL });

async function seedAdmin() {
  const correo     = process.env.ADMIN_EMAIL    || 'admin@fresas.com';
  const contrasenia = process.env.ADMIN_PASSWORD;

  if (!contrasenia) {
    console.error('ERROR: ADMIN_PASSWORD no definida en .env');
    process.exit(1);
  }

  // Verificar que el correo pase el CHECK de la BD (minuscula + formato)
  const correoNorm = correo.toLowerCase().trim();

  // ¿Ya existe?
  const existe = await pool.query(
    'SELECT id_usuario FROM usuarios WHERE correo = $1',
    [correoNorm]
  );
  if (existe.rows.length > 0) {
    console.log('El administrador ya existe (id:', existe.rows[0].id_usuario, '). Nada que hacer.');
    await pool.end();
    return;
  }

  // Obtener id del rol Administrador
  const rolRes = await pool.query(
    "SELECT id_rol FROM roles WHERE nombre_rol = 'Administrador'"
  );
  if (rolRes.rows.length === 0) {
    console.error('ERROR: rol Administrador no encontrado. Ejecuta el script SQL primero.');
    await pool.end();
    process.exit(1);
  }
  const id_rol = rolRes.rows[0].id_rol;

  // Hash de la contraseña (10 rondas, tal como exige bcrypt)
  const hash = await bcrypt.hash(contrasenia, 10);

  const result = await pool.query(
    `INSERT INTO usuarios (id_rol, nombre, apellido, correo, contrasenia)
     VALUES ($1, $2, $3, $4, $5)
     RETURNING id_usuario, correo`,
    [id_rol, 'Admin', 'Fresas', correoNorm, hash]
  );

  console.log('Administrador creado exitosamente:');
  console.log('  id_usuario:', result.rows[0].id_usuario);
  console.log('  correo:    ', result.rows[0].correo);
  console.log('  rol:        Administrador');

  await pool.end();
}

seedAdmin().catch(e => {
  console.error('ERROR inesperado:', e.message);
  pool.end();
  process.exit(1);
});
