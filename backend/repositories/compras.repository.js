'use strict';

const pool = require('../db');

/* ── LISTADO ── */
async function listar({ busqueda = '', estado }) {
  const params = [];
  let where = 'WHERE 1=1';
  if (busqueda) {
    params.push(`%${busqueda}%`);
    where += ` AND (pr.nombre_proveedor ILIKE $${params.length}
               OR c.id_compra::text    ILIKE $${params.length})`;
  }
  if (estado !== undefined && estado !== '') {
    params.push(estado); where += ` AND c.estado=$${params.length}`;
  }
  const r = await pool.query(
    `SELECT c.id_compra, c.fecha_compra, c.total_compra, c.estado,
            c.observaciones, pr.nombre_proveedor,
            u.nombre || ' ' || u.apellido AS usuario
     FROM compras c
     JOIN proveedores pr ON pr.id_proveedor = c.id_proveedor
     JOIN usuarios    u  ON u.id_usuario    = c.id_usuario
     ${where}
     ORDER BY c.fecha_compra DESC`,
    params
  );
  return r.rows;
}

/* ── DETALLE ── */
async function findById(id_compra) {
  const compra = await pool.query(
    `SELECT c.*, pr.nombre_proveedor,
            u.nombre || ' ' || u.apellido AS usuario
     FROM compras c
     JOIN proveedores pr ON pr.id_proveedor = c.id_proveedor
     JOIN usuarios    u  ON u.id_usuario    = c.id_usuario
     WHERE c.id_compra=$1`,
    [id_compra]
  );
  if (!compra.rows[0]) return null;

  const detalle = await pool.query(
    `SELECT dc.id_detalle_compra, dc.id_producto, dc.cantidad,
            dc.unidad_medida, dc.precio_unitario,
            p.presentacion, c.nombre_categoria, p.tipo_producto,
            l.id_lote, l.numero_lote, l.fecha_vencimiento, l.cantidad_disponible
     FROM detalle_compra dc
     JOIN productos  p ON p.id_producto  = dc.id_producto
     JOIN categorias c ON c.id_categoria = p.id_categoria
     LEFT JOIN lotes l ON l.id_detalle_compra = dc.id_detalle_compra
     WHERE dc.id_compra=$1
     ORDER BY dc.id_detalle_compra`,
    [id_compra]
  );
  return { ...compra.rows[0], detalle: detalle.rows };
}

/* ── CREAR COMPRA (transacción) ── */
async function crear({ id_proveedor, id_usuario, iva, descuento, observaciones, detalle }) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Calcular total: suma de (cantidad * precio_unitario) + iva - descuento
    let subtotal = 0;
    for (const d of detalle) {
      subtotal += Math.round(Number(d.cantidad) * Number(d.precio_unitario) * 100) / 100;
    }
    const total = Math.round((subtotal + Number(iva || 0) - Number(descuento || 0)) * 100) / 100;

    const compraR = await client.query(
      `INSERT INTO compras (id_proveedor, id_usuario, iva, descuento, total_compra, observaciones)
       VALUES ($1,$2,$3,$4,$5,$6) RETURNING id_compra`,
      [id_proveedor, id_usuario, iva || 0, descuento || 0, total, observaciones || null]
    );
    const id_compra = compraR.rows[0].id_compra;

    for (const d of detalle) {
      // Leer unidad_medida del producto
      const pR = await client.query(
        'SELECT unidad_medida FROM productos WHERE id_producto=$1', [d.id_producto]
      );
      const unidad = pR.rows[0]?.unidad_medida || 'kg';
      await client.query(
        `INSERT INTO detalle_compra (id_compra, id_producto, cantidad, unidad_medida, precio_unitario)
         VALUES ($1,$2,$3,$4,$5)`,
        [id_compra, d.id_producto, d.cantidad, unidad, d.precio_unitario]
      );
    }

    await client.query('COMMIT');
    return id_compra;
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

/* ── CREAR LOTE desde un detalle de compra (transacción) ── */
async function crearLote(id_detalle_compra, {
  numero_lote, fecha_vencimiento, tipo_empaque, id_ubicacion, es_transformable
}) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Verificar que el detalle existe y no tiene lote ya asignado
    const dcR = await client.query(
      `SELECT dc.id_detalle_compra, dc.cantidad, dc.id_compra
       FROM detalle_compra dc
       WHERE dc.id_detalle_compra=$1`,
      [id_detalle_compra]
    );
    if (!dcR.rows[0]) throw Object.assign(new Error('Detalle de compra no encontrado.'), { status: 404 });

    const loteExiste = await client.query(
      'SELECT id_lote FROM lotes WHERE id_detalle_compra=$1', [id_detalle_compra]
    );
    if (loteExiste.rows.length > 0) {
      throw Object.assign(new Error('Este detalle ya tiene un lote asociado.'), { status: 409 });
    }

    // Verificar unicidad de numero_lote
    const dupLote = await client.query('SELECT id_lote FROM lotes WHERE numero_lote=$1', [numero_lote]);
    if (dupLote.rows.length > 0) {
      throw Object.assign(new Error('Ya existe un lote con ese número.'), { status: 409 });
    }

    const { cantidad } = dcR.rows[0];

    const loteR = await client.query(
      `INSERT INTO lotes
         (numero_lote, id_detalle_compra, fecha_vencimiento, tipo_empaque,
          cantidad_disponible, id_ubicacion, es_transformable)
       VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING id_lote`,
      [numero_lote, id_detalle_compra, fecha_vencimiento, tipo_empaque,
       cantidad, id_ubicacion, es_transformable || false]
    );

    await client.query('COMMIT');
    return loteR.rows[0].id_lote;
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

/* ── ANULAR COMPRA ── */
async function anular(id_compra, { motivo }) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    // Solo se puede anular si no tiene lotes con movimientos de venta
    const ventasR = await client.query(
      `SELECT dv.id_detalle_venta
       FROM lotes l
       JOIN detalle_compra dc ON dc.id_detalle_compra = l.id_detalle_compra
       JOIN detalle_venta dv  ON dv.id_lote = l.id_lote
       WHERE dc.id_compra=$1 LIMIT 1`,
      [id_compra]
    );
    if (ventasR.rows.length > 0) {
      throw Object.assign(
        new Error('No se puede anular: la compra tiene lotes con ventas registradas.'),
        { status: 409 }
      );
    }
    await client.query('UPDATE compras SET estado=false WHERE id_compra=$1', [id_compra]);
    // Marcar lotes asociados como inactivos
    await client.query(
      `UPDATE lotes SET estado=false
       WHERE id_detalle_compra IN (
         SELECT id_detalle_compra FROM detalle_compra WHERE id_compra=$1
       )`,
      [id_compra]
    );
    await client.query('COMMIT');
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

module.exports = { listar, findById, crear, crearLote, anular };
