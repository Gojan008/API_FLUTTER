'use strict';

const pool = require('../db');

/* ── DEPARTAMENTOS (solo lectura) ── */
async function listarDepartamentos() {
  const r = await pool.query(
    'SELECT id_departamento, nombre_departamento FROM departamentos ORDER BY nombre_departamento'
  );
  return r.rows;
}

/* ── MUNICIPIOS (solo lectura; filtra por departamento) ── */
async function listarMunicipios(id_departamento) {
  const params = [];
  let where = '';
  if (id_departamento) { params.push(id_departamento); where = 'WHERE m.id_departamento=$1'; }
  const r = await pool.query(
    `SELECT m.id_municipio, m.nombre_municipio, m.id_departamento, d.nombre_departamento
     FROM municipios m
     JOIN departamentos d ON d.id_departamento = m.id_departamento
     ${where}
     ORDER BY m.nombre_municipio`,
    params
  );
  return r.rows;
}

/* ── UBICACIONES ── */
async function listarUbicaciones(estado) {
  const params = [];
  let where = '';
  if (estado !== undefined && estado !== '') { params.push(estado); where = 'WHERE estado=$1'; }
  const r = await pool.query(
    `SELECT id_ubicacion, nombre_ubicacion, estado FROM ubicaciones ${where} ORDER BY id_ubicacion`,
    params
  );
  return r.rows;
}

async function findUbicacionById(id) {
  const r = await pool.query('SELECT * FROM ubicaciones WHERE id_ubicacion=$1', [id]);
  return r.rows[0] || null;
}

async function findUbicacionByNombre(nombre) {
  const r = await pool.query('SELECT id_ubicacion FROM ubicaciones WHERE nombre_ubicacion=$1', [nombre]);
  return r.rows[0] || null;
}

async function crearUbicacion(nombre_ubicacion) {
  const r = await pool.query('INSERT INTO ubicaciones (nombre_ubicacion) VALUES ($1) RETURNING *', [nombre_ubicacion]);
  return r.rows[0];
}

async function editarUbicacion(id, nombre_ubicacion) {
  const r = await pool.query('UPDATE ubicaciones SET nombre_ubicacion=$1 WHERE id_ubicacion=$2 RETURNING *', [nombre_ubicacion, id]);
  return r.rows[0] || null;
}

async function cambiarEstadoUbicacion(id, estado) {
  const r = await pool.query('UPDATE ubicaciones SET estado=$1 WHERE id_ubicacion=$2 RETURNING *', [estado, id]);
  return r.rows[0] || null;
}

/* ── CATEGORÍAS ── */
async function listarCategorias(estado) {
  const params = [];
  let where = '';
  if (estado !== undefined && estado !== '') { params.push(estado); where = 'WHERE estado=$1'; }
  const r = await pool.query(
    `SELECT id_categoria, nombre_categoria, estado FROM categorias ${where} ORDER BY id_categoria`,
    params
  );
  return r.rows;
}

async function findCategoriaById(id) {
  const r = await pool.query('SELECT * FROM categorias WHERE id_categoria=$1', [id]);
  return r.rows[0] || null;
}

async function findCategoriaByNombre(nombre) {
  const r = await pool.query('SELECT id_categoria FROM categorias WHERE nombre_categoria=$1', [nombre]);
  return r.rows[0] || null;
}

async function crearCategoria(nombre_categoria) {
  const r = await pool.query('INSERT INTO categorias (nombre_categoria) VALUES ($1) RETURNING *', [nombre_categoria]);
  return r.rows[0];
}

async function editarCategoria(id, nombre_categoria) {
  const r = await pool.query('UPDATE categorias SET nombre_categoria=$1 WHERE id_categoria=$2 RETURNING *', [nombre_categoria, id]);
  return r.rows[0] || null;
}

async function cambiarEstadoCategoria(id, estado) {
  const r = await pool.query('UPDATE categorias SET estado=$1 WHERE id_categoria=$2 RETURNING *', [estado, id]);
  return r.rows[0] || null;
}

/* ── LOTES POR PRODUCTO (stock disponible, orden FEFO) ── */
async function listarLotesPorProducto(id_producto) {
  const r = await pool.query(
    `SELECT l.id_lote, l.numero_lote, l.cantidad_disponible, l.fecha_vencimiento,
            l.tipo_empaque, l.id_ubicacion, u.nombre_ubicacion,
            COALESCE(dc.id_producto, dp.id_producto) AS id_producto
     FROM lotes l
     JOIN ubicaciones u ON u.id_ubicacion = l.id_ubicacion
     LEFT JOIN detalle_compra dc     ON dc.id_detalle_compra    = l.id_detalle_compra
     LEFT JOIN detalle_produccion dp ON dp.id_detalle_produccion = l.id_detalle_produccion
     WHERE l.estado = true
       AND l.fecha_vencimiento >= CURRENT_DATE
       AND l.cantidad_disponible > 0
       AND COALESCE(dc.id_producto, dp.id_producto) = $1
     ORDER BY l.fecha_vencimiento ASC, l.id_lote ASC`,
    [id_producto]
  );
  return r.rows;
}

/* ── LOTES FRESCOS TRANSFORMABLES (selector de producción) ── */
async function listarLotesFrescosTransformables() {
  const r = await pool.query(
    `SELECT l.id_lote, l.numero_lote, l.cantidad_disponible, l.fecha_vencimiento,
            l.tipo_empaque, l.id_ubicacion, u.nombre_ubicacion,
            COALESCE(dc.id_producto, dp.id_producto) AS id_producto,
            p.presentacion, cat.nombre_categoria
     FROM lotes l
     JOIN ubicaciones u  ON u.id_ubicacion = l.id_ubicacion
     LEFT JOIN detalle_compra dc      ON dc.id_detalle_compra    = l.id_detalle_compra
     LEFT JOIN detalle_produccion dp  ON dp.id_detalle_produccion = l.id_detalle_produccion
     JOIN productos  p   ON p.id_producto  = COALESCE(dc.id_producto, dp.id_producto)
     JOIN categorias cat ON cat.id_categoria = p.id_categoria
     WHERE l.estado = true
       AND l.es_transformable = true
       AND l.fecha_vencimiento >= CURRENT_DATE
       AND l.cantidad_disponible > 0
       AND p.tipo_producto = 'Fresca'
     ORDER BY l.fecha_vencimiento ASC, l.id_lote ASC`
  );
  return r.rows;
}

module.exports = {
  listarDepartamentos, listarMunicipios,
  listarUbicaciones, findUbicacionById, findUbicacionByNombre,
  crearUbicacion, editarUbicacion, cambiarEstadoUbicacion,
  listarCategorias, findCategoriaById, findCategoriaByNombre,
  crearCategoria, editarCategoria, cambiarEstadoCategoria,
  listarLotesPorProducto,
  listarLotesFrescosTransformables,
};
