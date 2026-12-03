'use strict';

const repo = require('../repositories/catalogos.repository');

function parseBool(val) {
  if (val === 'true'  || val === true)  return true;
  if (val === 'false' || val === false) return false;
  return undefined;
}

/* ── DEPARTAMENTOS ── */
async function listarDepartamentos() { return repo.listarDepartamentos(); }

/* ── MUNICIPIOS ── */
async function listarMunicipios(id_departamento) {
  return repo.listarMunicipios(id_departamento);
}

/* ── UBICACIONES ── */
async function listarUbicaciones(query) {
  return repo.listarUbicaciones(parseBool(query.estado));
}

async function crearUbicacion({ nombre_ubicacion }) {
  if (!nombre_ubicacion) {
    const e = new Error('nombre_ubicacion es obligatorio.'); e.status = 400; throw e;
  }
  const existe = await repo.findUbicacionByNombre(nombre_ubicacion);
  if (existe) {
    const e = new Error('Ya existe una ubicación con ese nombre.'); e.status = 409; throw e;
  }
  return repo.crearUbicacion(nombre_ubicacion);
}

async function editarUbicacion(id, { nombre_ubicacion }) {
  if (!nombre_ubicacion) {
    const e = new Error('nombre_ubicacion es obligatorio.'); e.status = 400; throw e;
  }
  const actual = await repo.findUbicacionById(id);
  if (!actual) { const e = new Error('Ubicación no encontrada.'); e.status = 404; throw e; }
  const existe = await repo.findUbicacionByNombre(nombre_ubicacion);
  if (existe && existe.id_ubicacion !== Number(id)) {
    const e = new Error('Ya existe una ubicación con ese nombre.'); e.status = 409; throw e;
  }
  return repo.editarUbicacion(id, nombre_ubicacion);
}

async function cambiarEstadoUbicacion(id, estado) {
  if (typeof estado !== 'boolean') {
    const e = new Error('estado debe ser boolean.'); e.status = 400; throw e;
  }
  const u = await repo.findUbicacionById(id);
  if (!u) { const e = new Error('Ubicación no encontrada.'); e.status = 404; throw e; }
  return repo.cambiarEstadoUbicacion(id, estado);
}

/* ── CATEGORÍAS ── */
async function listarCategorias(query) {
  return repo.listarCategorias(parseBool(query.estado));
}

async function crearCategoria({ nombre_categoria }) {
  if (!nombre_categoria) {
    const e = new Error('nombre_categoria es obligatorio.'); e.status = 400; throw e;
  }
  const existe = await repo.findCategoriaByNombre(nombre_categoria);
  if (existe) {
    const e = new Error('Ya existe una categoría con ese nombre.'); e.status = 409; throw e;
  }
  return repo.crearCategoria(nombre_categoria);
}

async function editarCategoria(id, { nombre_categoria }) {
  if (!nombre_categoria) {
    const e = new Error('nombre_categoria es obligatorio.'); e.status = 400; throw e;
  }
  const actual = await repo.findCategoriaById(id);
  if (!actual) { const e = new Error('Categoría no encontrada.'); e.status = 404; throw e; }
  const existe = await repo.findCategoriaByNombre(nombre_categoria);
  if (existe && existe.id_categoria !== Number(id)) {
    const e = new Error('Ya existe una categoría con ese nombre.'); e.status = 409; throw e;
  }
  return repo.editarCategoria(id, nombre_categoria);
}

async function cambiarEstadoCategoria(id, estado) {
  if (typeof estado !== 'boolean') {
    const e = new Error('estado debe ser boolean.'); e.status = 400; throw e;
  }
  const c = await repo.findCategoriaById(id);
  if (!c) { const e = new Error('Categoría no encontrada.'); e.status = 404; throw e; }
  return repo.cambiarEstadoCategoria(id, estado);
}

module.exports = {
  listarDepartamentos, listarMunicipios,
  listarUbicaciones, crearUbicacion, editarUbicacion, cambiarEstadoUbicacion,
  listarCategorias, crearCategoria, editarCategoria, cambiarEstadoCategoria,
  listarLotesPorProducto,
  listarLotesFrescosTransformables,
};

/* ── LOTES POR PRODUCTO ── */
async function listarLotesPorProducto(id_producto) {
  if (!id_producto) {
    const e = new Error('El id_producto es obligatorio.'); e.status = 400; throw e;
  }
  const n = Number(id_producto);
  if (isNaN(n) || n <= 0) {
    const e = new Error('id_producto debe ser un número positivo.'); e.status = 400; throw e;
  }
  return repo.listarLotesPorProducto(n);
}

/* ── LOTES FRESCOS TRANSFORMABLES (para formulario de producción) ── */
async function listarLotesFrescosTransformables() {
  return repo.listarLotesFrescosTransformables();
}