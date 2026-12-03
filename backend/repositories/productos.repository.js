'use strict';

const pool = require('../db');

async function listar({ busqueda = '', estado, tipo_producto }) {
  const params = [];
  let where = 'WHERE 1=1';

  if (busqueda) {
    params.push(`%${busqueda}%`);
    where += ` AND (p.presentacion ILIKE $${params.length}
               OR c.nombre_categoria ILIKE $${params.length})`;
  }
  if (estado !== undefined && estado !== '') {
    params.push(estado); where += ` AND p.estado=$${params.length}`;
  }
  if (tipo_producto) {
    params.push(tipo_producto); where += ` AND p.tipo_producto=$${params.length}`;
  }

  const r = await pool.query(
    `SELECT p.id_producto, c.nombre_categoria, p.tipo_producto, p.presentacion,
            p.unidad_medida, p.peso_unidad_kg, p.precio_compra,
            p.precio_venta_detal, p.precio_venta_mayorista, p.stock_minimo, p.estado
     FROM productos p
     JOIN categorias c ON c.id_categoria = p.id_categoria
     ${where}
     ORDER BY p.id_producto`,
    params
  );
  return r.rows;
}

async function findById(id) {
  const r = await pool.query(
    `SELECT p.*, c.nombre_categoria
     FROM productos p JOIN categorias c ON c.id_categoria=p.id_categoria
     WHERE p.id_producto=$1`,
    [id]
  );
  return r.rows[0] || null;
}

async function findByVariante(id_categoria, tipo_producto, presentacion) {
  const r = await pool.query(
    `SELECT id_producto FROM productos
     WHERE id_categoria=$1 AND tipo_producto=$2 AND presentacion=$3`,
    [id_categoria, tipo_producto, presentacion]
  );
  return r.rows[0] || null;
}

async function crear(datos) {
  const { id_categoria, tipo_producto, presentacion, unidad_medida, peso_unidad_kg,
          precio_compra, precio_venta_detal, precio_venta_mayorista, stock_minimo } = datos;
  const r = await pool.query(
    `INSERT INTO productos
       (id_categoria, tipo_producto, presentacion, unidad_medida, peso_unidad_kg,
        precio_compra, precio_venta_detal, precio_venta_mayorista, stock_minimo)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) RETURNING id_producto`,
    [id_categoria, tipo_producto, presentacion, unidad_medida,
     peso_unidad_kg || null, precio_compra || 0,
     precio_venta_detal || 0, precio_venta_mayorista || 0, stock_minimo || 0]
  );
  return r.rows[0].id_producto;
}

async function editar(id, datos) {
  const campos = [];
  const params = [];
  const allow  = ['id_categoria','tipo_producto','presentacion','unidad_medida',
                  'peso_unidad_kg','precio_compra','precio_venta_detal',
                  'precio_venta_mayorista','stock_minimo'];
  for (const k of allow) {
    if (datos[k] !== undefined) {
      params.push(datos[k]); campos.push(`${k}=$${params.length}`);
    }
  }
  if (campos.length === 0) return;
  params.push(id);
  await pool.query(
    `UPDATE productos SET ${campos.join(',')} WHERE id_producto=$${params.length}`,
    params
  );
}

async function cambiarEstado(id, estado) {
  await pool.query('UPDATE productos SET estado=$1 WHERE id_producto=$2', [estado, id]);
}

async function eliminar(id) {
  try {
    await pool.query('DELETE FROM productos WHERE id_producto=$1', [id]);
  } catch (err) {
    if (err.code === '23503') {
      const error = new Error('No se puede eliminar: el producto tiene registros asociados.');
      error.status = 409;
      throw error;
    }
    throw err;
  }
}

// Stock desde la vista (todos los productos)
async function stock() {
  const r = await pool.query(
    `SELECT p.id_producto, c.nombre_categoria, p.tipo_producto, p.presentacion,
            p.unidad_medida, s.stock_vendible, s.stock_vencido,
            p.stock_minimo, s.stock_bajo
     FROM v_stock_producto s
     JOIN productos p ON p.id_producto = s.id_producto
     JOIN categorias c ON c.id_categoria = p.id_categoria
     ORDER BY p.id_producto`
  );
  return r.rows;
}

module.exports = { listar, findById, findByVariante, crear, editar, cambiarEstado, eliminar, stock };
