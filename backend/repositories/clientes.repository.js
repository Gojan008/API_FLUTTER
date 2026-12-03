'use strict';

const pool = require('../db');

async function listar({ busqueda = '', estado }) {
  const params = [];
  let where = 'WHERE 1=1';
  if (busqueda) {
    params.push(`%${busqueda}%`);
    where += ` AND (c.nombre_cliente ILIKE $${params.length}
               OR c.numero_documento ILIKE $${params.length}
               OR c.correo ILIKE $${params.length})`;
  }
  if (estado !== undefined && estado !== '') {
    params.push(estado); where += ` AND c.estado=$${params.length}`;
  }
  const r = await pool.query(
    `SELECT c.numero_documento, c.tipo_documento, c.nombre_cliente,
            c.telefono, c.correo, c.direccion, c.estado,
            m.nombre_municipio, d.nombre_departamento
     FROM clientes c
     LEFT JOIN municipios m ON m.id_municipio=c.id_municipio
     LEFT JOIN departamentos d ON d.id_departamento=m.id_departamento
     ${where}
     ORDER BY c.nombre_cliente`,
    params
  );
  return r.rows;
}

async function findByDocumento(numero_documento) {
  const r = await pool.query(
    `SELECT c.*, m.nombre_municipio, d.nombre_departamento
     FROM clientes c
     LEFT JOIN municipios m ON m.id_municipio=c.id_municipio
     LEFT JOIN departamentos d ON d.id_departamento=m.id_departamento
     WHERE c.numero_documento=$1`,
    [numero_documento]
  );
  return r.rows[0] || null;
}

// Detecta qué campo está duplicado antes de insertar
async function checkDuplicado(numero_documento, nombre_cliente, correo, excluir = null) {
  if (numero_documento !== excluir) {
    const r = await pool.query(
      'SELECT numero_documento FROM clientes WHERE numero_documento=$1', [numero_documento]
    );
    if (r.rows.length) return 'numero_documento';
  }
  const rn = await pool.query(
    `SELECT numero_documento FROM clientes
     WHERE nombre_cliente=$1 ${excluir ? 'AND numero_documento<>$2' : ''}`,
    excluir ? [nombre_cliente, excluir] : [nombre_cliente]
  );
  if (rn.rows.length) return 'nombre_cliente';
  if (correo) {
    const rc = await pool.query(
      `SELECT numero_documento FROM clientes
       WHERE correo=$1 ${excluir ? 'AND numero_documento<>$2' : ''}`,
      excluir ? [correo, excluir] : [correo]
    );
    if (rc.rows.length) return 'correo';
  }
  return null;
}

async function crear(datos) {
  const { numero_documento, tipo_documento, nombre_cliente,
          telefono, correo, direccion, id_municipio } = datos;
  await pool.query(
    `INSERT INTO clientes
       (numero_documento, tipo_documento, nombre_cliente, telefono, correo, direccion, id_municipio)
     VALUES ($1,$2,$3,$4,$5,$6,$7)`,
    [numero_documento, tipo_documento, nombre_cliente,
     telefono||null, correo||null, direccion||null, id_municipio||null]
  );
}

async function editar(numero_documento, datos) {
  const campos = [];
  const params = [];
  for (const k of ['tipo_documento','nombre_cliente','telefono','correo','direccion','id_municipio']) {
    if (datos[k] !== undefined) { params.push(datos[k]); campos.push(`${k}=$${params.length}`); }
  }
  if (campos.length === 0) return;
  params.push(numero_documento);
  await pool.query(
    `UPDATE clientes SET ${campos.join(',')} WHERE numero_documento=$${params.length}`,
    params
  );
}

async function cambiarEstado(numero_documento, estado) {
  await pool.query(
    'UPDATE clientes SET estado=$1 WHERE numero_documento=$2', [estado, numero_documento]
  );
}

async function eliminar(numero_documento) {
  try {
    await pool.query(
      'DELETE FROM clientes WHERE numero_documento=$1',
      [numero_documento],
    );
  } catch (err) {
    if (err.code === '23503') {
      const error = new Error('No se puede eliminar: el cliente tiene registros asociados.');
      error.status = 409;
      throw error;
    }
    throw err;
  }
}

module.exports = { listar, findByDocumento, checkDuplicado, crear, editar, cambiarEstado, eliminar };
