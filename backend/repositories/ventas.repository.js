'use strict';

const pool = require('../db');

async function listar({ busqueda = '', estado }) {
  const params = [];
  let where = 'WHERE 1=1';
  if (busqueda) {
    params.push(`%${busqueda}%`);
    where += ` AND (v.numero_documento ILIKE $${params.length}
               OR c.nombre_cliente    ILIKE $${params.length})`;
  }
  if (estado !== undefined && estado !== '') {
    params.push(estado); where += ` AND v.estado=$${params.length}`;
  }
  const r = await pool.query(
    `SELECT v.id_venta, v.numero_documento, c.nombre_cliente,
            v.tipo_venta, v.fecha_venta, v.total_pagar, v.estado,
            u.nombre || ' ' || u.apellido AS usuario
     FROM ventas v
     JOIN clientes c ON c.numero_documento = v.numero_documento
     JOIN usuarios u ON u.id_usuario       = v.id_usuario
     ${where}
     ORDER BY v.fecha_venta DESC`,
    params
  );
  return r.rows;
}

async function findById(id_venta) {
  const vR = await pool.query(
    `SELECT v.*, c.nombre_cliente, u.nombre || ' ' || u.apellido AS usuario
     FROM ventas v
     JOIN clientes c ON c.numero_documento = v.numero_documento
     JOIN usuarios u ON u.id_usuario       = v.id_usuario
     WHERE v.id_venta=$1`,
    [id_venta]
  );
  if (!vR.rows[0]) return null;

  const detalle = await pool.query(
    `SELECT dv.id_detalle_venta, dv.id_producto, dv.id_lote,
            dv.cantidad, dv.unidad_medida, dv.precio_unitario,
            p.presentacion, cat.nombre_categoria, l.numero_lote
     FROM detalle_venta dv
     JOIN productos  p   ON p.id_producto  = dv.id_producto
     JOIN categorias cat ON cat.id_categoria = p.id_categoria
     JOIN lotes      l   ON l.id_lote       = dv.id_lote
     WHERE dv.id_venta=$1`,
    [id_venta]
  );

  const pagos = await pool.query(
    'SELECT metodo_pago, monto_recibido, referencia FROM pagos_venta WHERE id_venta=$1',
    [id_venta]
  );

  return { ...vR.rows[0], detalle: detalle.rows, pagos: pagos.rows };
}

/**
 * Crea la venta completa de forma atómica (FEFO).
 * items: [{id_producto, cantidad}] (si se envía id_lote se usa ese, sino FEFO)
 * pagos: [{metodo, monto_recibido, referencia}]
 * iva, descuento_total opcionales (valores en pesos)
 */
async function crear({ numero_documento, id_usuario, tipo_venta, items, pagos, iva = 0, descuento_total = 0, fecha_venta }) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Precio según tipo de venta
    const precioCol = tipo_venta === 'Detal'
      ? 'precio_venta_detal'
      : 'precio_venta_mayorista';

    let subtotalTotal = 0;
    const lineasDetalle = [];

    for (const item of items) {
      let pendiente = Number(item.cantidad);

      // Obtener unidad_medida y precio del producto
      const prdR = await client.query(
        `SELECT unidad_medida, ${precioCol} AS precio FROM productos WHERE id_producto=$1`,
        [item.id_producto]
      );
      if (!prdR.rows[0]) {
        throw Object.assign(
          new Error(`Producto ${item.id_producto} no encontrado.`), { status: 404 }
        );
      }
      const { unidad_medida, precio } = prdR.rows[0];

      // Si el cliente envió id_lote específico, usarlo; si el stock del lote
      // no alcanza, el resto se toma por FEFO (asignación mixta válida).
      if (item.id_lote) {
        const loteR = await client.query(
          `SELECT id_lote, cantidad_disponible, fecha_vencimiento
           FROM lotes
           WHERE id_lote=$1 AND estado=true
             AND fecha_vencimiento >= CURRENT_DATE
           FOR UPDATE`,
          [item.id_lote]
        );
        if (!loteR.rows[0]) {
          throw Object.assign(
            new Error(`Lote ${item.id_lote} no disponible o vencido.`), { status: 409 }
          );
        }
        const dispLote = Number(loteR.rows[0].cantidad_disponible);
        const tomarLote = Math.min(pendiente, dispLote);

        if (tomarLote > 0) {
          await client.query(
            'UPDATE lotes SET cantidad_disponible = cantidad_disponible - $1 WHERE id_lote=$2',
            [tomarLote, item.id_lote]
          );
          const subtotal = Math.round(tomarLote * Number(precio) * 100) / 100;
          subtotalTotal += subtotal;
          lineasDetalle.push({
            id_producto:    item.id_producto,
            id_lote:         item.id_lote,
            cantidad:        tomarLote,
            unidad_medida,
            precio_unitario: Number(precio),
          });
          pendiente -= tomarLote;
        }

        // Si el lote elegido cubrió todo, continuar con el siguiente ítem
        if (pendiente <= 0) continue;
        // Si no cubrió, el resto cae al flujo FEFO general (abajo)
      }

      // FEFO: lotes activos, no vencidos, con stock > 0, MÁS PRÓXIMOS a vencer primero.
      const idLotesR = await client.query(
        `SELECT l.id_lote
         FROM lotes l
         WHERE (
           l.id_detalle_compra IN (
             SELECT dc.id_detalle_compra FROM detalle_compra dc
             WHERE dc.id_producto = $1
           )
           OR
           l.id_detalle_produccion IN (
             SELECT dp.id_detalle_produccion FROM detalle_produccion dp
             WHERE dp.id_producto = $1
           )
         )
         AND l.estado = true
         AND l.fecha_vencimiento >= CURRENT_DATE
         AND l.cantidad_disponible > 0`,
        [item.id_producto]
      );
      const idsParaBloquear = idLotesR.rows.map(r => r.id_lote);

      let lotesR = { rows: [] };
      if (idsParaBloquear.length > 0) {
        const placeholders = idsParaBloquear.map((_, i) => `$${i + 1}`).join(',');
        lotesR = await client.query(
          `SELECT id_lote, cantidad_disponible
           FROM lotes
           WHERE id_lote IN (${placeholders})
             AND estado = true
             AND fecha_vencimiento >= CURRENT_DATE
             AND cantidad_disponible > 0
           ORDER BY fecha_vencimiento ASC, id_lote ASC
           FOR UPDATE`,
          idsParaBloquear
        );
      }

      // Calcular si hay stock total suficiente ANTES de descontar
      const stockTotal = lotesR.rows.reduce(
        (acc, l) => acc + Number(l.cantidad_disponible), 0
      );
      if (stockTotal < pendiente) {
        throw Object.assign(
          new Error(
            `Stock insuficiente para producto ${item.id_producto}. ` +
            `Disponible: ${stockTotal}, solicitado: ${pendiente}.`
          ),
          { status: 409 }
        );
      }

      // Descontar lote a lote (FEFO)
      for (const lote of lotesR.rows) {
        if (pendiente <= 0) break;
        const tomar = Math.min(pendiente, Number(lote.cantidad_disponible));

        await client.query(
          'UPDATE lotes SET cantidad_disponible = cantidad_disponible - $1 WHERE id_lote=$2',
          [tomar, lote.id_lote]
        );

        const subtotal = Math.round(tomar * Number(precio) * 100) / 100;
        subtotalTotal += subtotal;
        lineasDetalle.push({
          id_producto:    item.id_producto,
          id_lote:        lote.id_lote,
          cantidad:       tomar,
          unidad_medida,
          precio_unitario: Number(precio),
        });
        pendiente -= tomar;
      }
    }

    // Totales: subtotal - descuento_total + iva
    const ivaVal = Number(iva) || 0;
    const descVal = Number(descuento_total) || 0;
    const total_pagar = Math.round((subtotalTotal - descVal + ivaVal) * 100) / 100;
    if (total_pagar < 0) {
      throw Object.assign(
        new Error('El total a pagar no puede ser negativo (descuento superior al subtotal).'),
        { status: 400 }
      );
    }

    // ── Validación SERVER-SIDE: los pagos deben cubrir el total ──
    const sumaPagos = pagos.reduce(
      (acc, p) => acc + Number(p.monto_recibido || 0), 0
    );
    if (Math.round(sumaPagos * 100) / 100 < total_pagar) {
      throw Object.assign(
        new Error(
          `Los pagos no cubren el total de la venta. ` +
          `Total: $${total_pagar}, recibido: $${Math.round(sumaPagos * 100) / 100}.`
        ),
        { status: 400 }
      );
    }

    // Insertar venta
    const fechaVal = fecha_venta ? new Date(fecha_venta) : null;
    if (fechaVal && Number.isNaN(fechaVal.getTime())) {
      throw Object.assign(new Error('fecha_venta no válida.'), { status: 400 });
    }
    const ventaR = fechaVal
      ? await client.query(
          `INSERT INTO ventas (numero_documento, id_usuario, tipo_venta, fecha_venta, iva, descuento_total, total_pagar)
           VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING id_venta`,
          [numero_documento, id_usuario, tipo_venta, fechaVal, ivaVal, descVal, total_pagar],
        )
      : await client.query(
          `INSERT INTO ventas (numero_documento, id_usuario, tipo_venta, iva, descuento_total, total_pagar)
           VALUES ($1,$2,$3,$4,$5,$6) RETURNING id_venta`,
          [numero_documento, id_usuario, tipo_venta, ivaVal, descVal, total_pagar],
        );
    const id_venta = ventaR.rows[0].id_venta;

    // Insertar detalle_venta
    for (const linea of lineasDetalle) {
      await client.query(
        `INSERT INTO detalle_venta
           (id_venta, id_producto, id_lote, cantidad, unidad_medida, precio_unitario)
         VALUES ($1,$2,$3,$4,$5,$6)`,
        [id_venta, linea.id_producto, linea.id_lote,
         linea.cantidad, linea.unidad_medida, linea.precio_unitario]
      );
    }

    // Insertar pagos
    for (const pago of pagos) {
      await client.query(
        `INSERT INTO pagos_venta (id_venta, metodo_pago, monto_recibido, referencia)
         VALUES ($1,$2,$3,$4)`,
        [id_venta, pago.metodo, pago.monto_recibido, pago.referencia || null]
      );
    }

    await client.query('COMMIT');
    return id_venta;
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

/**
 * Actualiza campos editables de la venta (sin modificar detalle).
 * Solo permite cambiar: numero_documento, tipo_venta, iva, descuento_total,
 *   y recalcula total_pagar = subtotal - descuento_total + iva.
 */
async function actualizar(id_venta, { numero_documento, tipo_venta, iva, descuento_total }) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Verificar que la venta exista y esté activa
    const ventaR = await client.query(
      'SELECT estado FROM ventas WHERE id_venta=$1', [id_venta]
    );
    if (!ventaR.rows[0]) {
      throw Object.assign(new Error('Venta no encontrada.'), { status: 404 });
    }
    if (!ventaR.rows[0].estado) {
      throw Object.assign(new Error('No se puede editar una venta anulada.'), { status: 409 });
    }

    // Calcular subtotal actual
    const subtotalR = await client.query(
      `SELECT SUM(dv.cantidad * dv.precio_unitario) AS subtotal
       FROM detalle_venta dv WHERE dv.id_venta=$1`,
      [id_venta]
    );
    const subtotal = Number(subtotalR.rows[0]?.subtotal) || 0;

    // Validar que tipo_venta sea válido si se envió
    if (tipo_venta && !['Detal', 'Mayorista'].includes(tipo_venta)) {
      throw Object.assign(new Error('tipo_venta debe ser Detal o Mayorista.'), { status: 400 });
    }

    // Calcular nuevo total
    const ivaVal = iva === undefined ? 0 : Number(iva);
    const descVal = descuento_total === undefined ? 0 : Number(descuento_total);
    const total_pagar = Math.round((subtotal - descVal + ivaVal) * 100) / 100;
    if (total_pagar < 0) {
      throw Object.assign(
        new Error('El total a pagar no puede ser negativo.'), { status: 400 }
      );
    }

    // Construir SET dinámico
    const updates = [];
    const params = [];
    let idx = 1;

    if (numero_documento !== undefined) {
      updates.push(`numero_documento = $${idx++}`); params.push(numero_documento);
    }
    if (tipo_venta !== undefined) {
      updates.push(`tipo_venta = $${idx++}`); params.push(tipo_venta);
    }
    if (iva !== undefined) {
      updates.push(`iva = $${idx++}`); params.push(ivaVal);
    }
    if (descuento_total !== undefined) {
      updates.push(`descuento_total = $${idx++}`); params.push(descVal);
    }
    // total_pagar siempre se recalcula
    updates.push(`total_pagar = $${idx++}`); params.push(total_pagar);

    if (updates.length === 0) {
      await client.query('ROLLBACK');
      throw Object.assign(new Error('No hay campos para actualizar.'), { status: 400 });
    }

    params.push(id_venta);
    await client.query(
      `UPDATE ventas SET ${updates.join(', ')} WHERE id_venta=$${params.length}`,
      params
    );

    await client.query('COMMIT');
    return findById(id_venta);
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

/**
 * Anula la venta y devuelve stock a los lotes.
 */
async function anular(id_venta, motivo_anulacion) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const vR = await client.query(
      'SELECT estado FROM ventas WHERE id_venta=$1', [id_venta]
    );
    if (!vR.rows[0]) throw Object.assign(new Error('Venta no encontrada.'), { status: 404 });
    if (!vR.rows[0].estado) {
      throw Object.assign(new Error('La venta ya está anulada.'), { status: 409 });
    }

    // Devolver stock a cada lote del detalle
    const detalleR = await client.query(
      'SELECT id_lote, cantidad FROM detalle_venta WHERE id_venta=$1', [id_venta]
    );
    for (const linea of detalleR.rows) {
      await client.query(
        'UPDATE lotes SET cantidad_disponible = cantidad_disponible + $1 WHERE id_lote=$2',
        [linea.cantidad, linea.id_lote]
      );
    }

    // Marcar venta como anulada con motivo
    await client.query(
      `UPDATE ventas SET estado=false, motivo_anulacion=$1 WHERE id_venta=$2`,
      [motivo_anulacion, id_venta]
    );

    await client.query('COMMIT');
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

async function eliminar(id_venta) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const ventaR = await client.query(
      'SELECT estado FROM ventas WHERE id_venta=$1',
      [id_venta],
    );
    if (!ventaR.rows[0]) {
      throw Object.assign(new Error('Venta no encontrada.'), { status: 404 });
    }
    if (ventaR.rows[0].estado) {
      throw Object.assign(
        new Error('Solo se pueden eliminar ventas anuladas. Anule la venta antes de eliminarla.'),
        { status: 409 },
      );
    }

    await client.query('DELETE FROM pagos_venta WHERE id_venta=$1', [id_venta]);
    await client.query('DELETE FROM detalle_venta WHERE id_venta=$1', [id_venta]);
    await client.query('DELETE FROM ventas WHERE id_venta=$1', [id_venta]);
    await client.query('COMMIT');
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

module.exports = { listar, findById, crear, actualizar, anular, eliminar };
