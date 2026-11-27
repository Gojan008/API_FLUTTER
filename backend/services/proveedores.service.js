'use strict';

const repo = require('../repositories/proveedores.repository');

function parseBool(val) {
  if (val === 'true'  || val === true)  return true;
  if (val === 'false' || val === false) return false;
  return undefined;
}

async function listar(query) {
  return repo.listar({ busqueda: query.busqueda||'', estado: parseBool(query.estado) });
}

async function detalle(id) {
  const p = await repo.findById(id);
  if (!p) { const e = new Error('Proveedor no encontrado.'); e.status = 404; throw e; }
  return p;
}

async function crear(datos) {
  if (!datos.nombre_proveedor) {
    const e = new Error('nombre_proveedor es obligatorio.'); e.status = 400; throw e;
  }
  const id = await repo.crear(datos);
  return repo.findById(id);
}

async function editar(id, datos) {
  const p = await repo.findById(id);
  if (!p) { const e = new Error('Proveedor no encontrado.'); e.status = 404; throw e; }
  await repo.editar(id, datos);
  return repo.findById(id);
}

async function cambiarEstado(id, estado) {
  if (typeof estado !== 'boolean') {
    const e = new Error('estado debe ser boolean.'); e.status = 400; throw e;
  }
  const p = await repo.findById(id);
  if (!p) { const e = new Error('Proveedor no encontrado.'); e.status = 404; throw e; }
  await repo.cambiarEstado(id, estado);
  return repo.findById(id);
}

module.exports = { listar, detalle, crear, editar, cambiarEstado };
