'use strict';

const pool = require('../db');

async function listar({ busqueda = '', estado }) {
  const params = [];
  let where = 'WHERE 1=1';
  if (busqueda) {
    params.push(`%${busqueda}%`);
    where += ` AND (pr.nombre_proveedor ILIKE $${params.length}
               OR pr.correo ILIKE $${params.length})`;
  }
  if (estado !== undefined && estado !== '') {
    params.push(estado); where += ` AND pr.estado=$${params.length}`;
  }
  const r = await pool.query(
    `SELECT pr.id_proveedor, pr.nombre_proveedor, pr.telefono, pr.correo,
            pr.direccion, pr.estado, m.nombre_municipio, d.nombre_departamento
     FROM proveedores pr
     LEFT JOIN municipios m ON m.id_municipio=pr.id_municipio
     LEFT JOIN departamentos d ON d.id_departamento=m.id_departamento
     ${where}
     ORDER BY pr.id_proveedor`,
    params
  );
  return r.rows;
}

async function findById(id) {
  const r = await pool.query(
    `SELECT pr.*, m.nombre_municipio, d.nombre_departamento
     FROM proveedores pr
     LEFT JOIN municipios m ON m.id_municipio=pr.id_municipio
     LEFT JOIN departamentos d ON d.id_departamento=m.id_departamento
     WHERE pr.id_proveedor=$1`,
    [id]
  );
  return r.rows[0] || null;
}

async function crear(datos) {
  const { nombre_proveedor, telefono, correo, direccion, id_municipio } = datos;
  const r = await pool.query(
    `INSERT INTO proveedores (nombre_proveedor, telefono, correo, direccion, id_municipio)
     VALUES ($1,$2,$3,$4,$5) RETURNING id_proveedor`,
    [nombre_proveedor, telefono||null, correo||null, direccion||null, id_municipio||null]
  );
  return r.rows[0].id_proveedor;
}

async function editar(id, datos) {
  const campos = [];
  const params = [];
  for (const k of ['nombre_proveedor','telefono','correo','direccion','id_municipio']) {
    if (datos[k] !== undefined) { params.push(datos[k]); campos.push(`${k}=$${params.length}`); }
  }
  if (campos.length === 0) return;
  params.push(id);
  await pool.query(
    `UPDATE proveedores SET ${campos.join(',')} WHERE id_proveedor=$${params.length}`,
    params
  );
}

async function cambiarEstado(id, estado) {
  await pool.query('UPDATE proveedores SET estado=$1 WHERE id_proveedor=$2', [estado, id]);
}

module.exports = { listar, findById, crear, editar, cambiarEstado };
