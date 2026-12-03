'use strict';

const repo = require('../repositories/productos.repository');

function parseBool(val) {
  if (val === 'true'  || val === true)  return true;
  if (val === 'false' || val === false) return false;
  return undefined;
}

async function listar(query) {
  return repo.listar({
    busqueda:      query.busqueda || '',
    estado:        parseBool(query.estado),
    tipo_producto: query.tipo_producto || '',
  });
}

async function detalle(id) {
  const p = await repo.findById(id);
  if (!p) { const e = new Error('Producto no encontrado.'); e.status = 404; throw e; }
  return p;
}

async function crear(datos) {
  const { id_categoria, tipo_producto, presentacion, unidad_medida } = datos;
  if (!id_categoria || !tipo_producto || !presentacion || !unidad_medida) {
    const e = new Error('Campos obligatorios: id_categoria, tipo_producto, presentacion, unidad_medida.');
    e.status = 400; throw e;
  }
  if (!['Fresca','Congelada'].includes(tipo_producto)) {
    const e = new Error('tipo_producto debe ser Fresca o Congelada.'); e.status = 400; throw e;
  }
  // Unicidad de variante (lo verifica la BD, pero anticipamos el error 409)
  const dup = await repo.findByVariante(id_categoria, tipo_producto, presentacion);
  if (dup) {
    const e = new Error('Ya existe un producto con esa combinación de categoría, tipo y presentación.');
    e.status = 409; throw e;
  }
  const id = await repo.crear(datos);
  return repo.findById(id);
}

async function editar(id, datos) {
  const p = await repo.findById(id);
  if (!p) { const e = new Error('Producto no encontrado.'); e.status = 404; throw e; }
  if (datos.tipo_producto && !['Fresca','Congelada'].includes(datos.tipo_producto)) {
    const e = new Error('tipo_producto debe ser Fresca o Congelada.'); e.status = 400; throw e;
  }
  await repo.editar(id, datos);
  return repo.findById(id);
}

async function cambiarEstado(id, estado) {
  if (typeof estado !== 'boolean') {
    const e = new Error('estado debe ser boolean.'); e.status = 400; throw e;
  }
  const p = await repo.findById(id);
  if (!p) { const e = new Error('Producto no encontrado.'); e.status = 404; throw e; }
  await repo.cambiarEstado(id, estado);
  return repo.findById(id);
}

async function eliminar(id) {
  const p = await repo.findById(id);
  if (!p) { const e = new Error('Producto no encontrado.'); e.status = 404; throw e; }
  await repo.eliminar(id);
}

async function stock() {
  return repo.stock();
}

module.exports = { listar, detalle, crear, editar, cambiarEstado, eliminar, stock };
