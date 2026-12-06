'use strict';

const pool = require('../db');

/* ── LISTAR con búsqueda opcional y filtro de estado ── */
async function listar({ busqueda = '', estado = '' }) {
  const params = [];
  const conds = [];

  if (busqueda) {
    params.push(`%${busqueda}%`);
    conds.push(`(l.numero_lote ILIKE $${params.length}
               OR u.nombre || ' ' || u.apellido ILIKE $${params.length})`);
  }
  if (estado) {
    params.push(estado);
    conds.push(`pr.estado = $${params.length}`);
  }

  const where = conds.length ? 'WHERE ' + conds.join(' AND ') : '';

  const r = await pool.query(
    `SELECT pr.id_produccion, pr.id_lote_origen, pr.fecha_produccion,
            pr.cantidad_a_procesar, pr.merma, pr.merma_estimada,
            pr.cantidad_estimada_congelada, pr.estado,
            pr.fecha_finalizacion, pr.observaciones,
            l.numero_lote,
            pr.id_producto_salida,
            p.presentacion AS presentacion_salida,
            p.unidad_medida AS unidad_medida_salida,
            p.peso_unidad_kg AS peso_unidad_salida_kg,
            c.nombre_categoria AS categoria_salida,
            u.nombre || ' ' || u.apellido AS usuario
     FROM produccion pr
     JOIN lotes    l ON l.id_lote    = pr.id_lote_origen
     LEFT JOIN productos p ON p.id_producto = pr.id_producto_salida
     LEFT JOIN categorias c ON c.id_categoria = p.id_categoria
     JOIN usuarios u ON u.id_usuario = pr.id_usuario
     ${where}
     ORDER BY pr.fecha_produccion DESC`,
    params
  );
  return r.rows;
}

/* ── DETALLE completo con sub-tabla ── */
async function findById(id_produccion) {
  const pR = await pool.query(
    `SELECT pr.*, l.numero_lote,
            l.cantidad_disponible AS stock_lote_origen,
            p.presentacion AS presentacion_salida,
            p.unidad_medida AS unidad_medida_salida,
            p.peso_unidad_kg AS peso_unidad_salida_kg,
            c.nombre_categoria AS categoria_salida,
            u.nombre || ' ' || u.apellido AS usuario
     FROM produccion pr
     JOIN lotes    l ON l.id_lote    = pr.id_lote_origen
     LEFT JOIN productos p ON p.id_producto = pr.id_producto_salida
     LEFT JOIN categorias c ON c.id_categoria = p.id_categoria
     JOIN usuarios u ON u.id_usuario = pr.id_usuario
     WHERE pr.id_produccion = $1`,
    [id_produccion]
  );
  if (!pR.rows[0]) return null;

  const detalle = await pool.query(
    `SELECT dp.id_detalle_produccion, dp.id_produccion,
            dp.id_producto, dp.cantidad_obtenida, dp.unidad_medida,
            p.presentacion, p.tipo_producto, c.nombre_categoria,
            lt.id_lote, lt.numero_lote
     FROM detalle_produccion dp
     JOIN productos  p  ON p.id_producto  = dp.id_producto
     JOIN categorias c  ON c.id_categoria = p.id_categoria
     LEFT JOIN lotes lt ON lt.id_detalle_produccion = dp.id_detalle_produccion
     WHERE dp.id_produccion = $1`,
    [id_produccion]
  );
  return { ...pR.rows[0], detalle: detalle.rows };
}

/* ── INICIAR producción (estado 'En proceso') ── */
async function iniciar({
  id_usuario, id_lote_origen, cantidad_a_procesar,
  observaciones, merma_estimada, cantidad_estimada_congelada,
  id_producto_salida,
}) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Lote con datos del producto para validar tipo
    const lR = await client.query(
      `SELECT l.id_lote, l.cantidad_disponible, l.es_transformable,
              l.estado, l.fecha_vencimiento,
              COALESCE(dc.id_producto, dp.id_producto) AS id_producto
       FROM lotes l
       LEFT JOIN detalle_compra dc      ON dc.id_detalle_compra    = l.id_detalle_compra
       LEFT JOIN detalle_produccion dp  ON dp.id_detalle_produccion = l.id_detalle_produccion
       WHERE l.id_lote = $1`,
      [id_lote_origen]
    );
    const lote = lR.rows[0];
    if (!lote) {
      throw Object.assign(new Error('Lote origen no encontrado.'), { status: 404 });
    }
    if (!lote.estado) {
      throw Object.assign(new Error('El lote origen está inactivo.'), { status: 409 });
    }
    if (new Date(lote.fecha_vencimiento) < new Date()) {
      throw Object.assign(new Error('El lote origen está vencido.'), { status: 409 });
    }
    if (!lote.es_transformable) {
      throw Object.assign(
        new Error('El lote no está marcado como transformable (es_transformable=false).'),
        { status: 409 }
      );
    }

    const prodR = await client.query(
      'SELECT tipo_producto FROM productos WHERE id_producto = $1',
      [lote.id_producto]
    );
    if (!prodR.rows[0] || prodR.rows[0].tipo_producto !== 'Fresca') {
      throw Object.assign(
        new Error('Solo se puede iniciar producción desde un lote de fresa Fresca.'),
        { status: 409 }
      );
    }

    if (Number(lote.cantidad_disponible) < Number(cantidad_a_procesar)) {
      throw Object.assign(
        new Error(
          `Stock insuficiente en el lote. ` +
          `Disponible: ${lote.cantidad_disponible} kg, solicitado: ${cantidad_a_procesar} kg.`
        ),
        { status: 409 }
      );
    }

    if (id_producto_salida != null) {
      const salidaR = await client.query(
        `SELECT id_producto FROM productos
         WHERE id_producto = $1 AND tipo_producto = 'Congelada' AND estado = true`,
        [id_producto_salida]
      );
      if (!salidaR.rows[0]) {
        throw Object.assign(
          new Error('La presentación de salida debe ser un producto Congelado activo.'),
          { status: 400 }
        );
      }
    }

    const r = await client.query(
      `INSERT INTO produccion
         (id_usuario, id_lote_origen, cantidad_a_procesar,
          observaciones, merma_estimada, cantidad_estimada_congelada,
          id_producto_salida)
       VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING id_produccion`,
      [
        id_usuario,
        id_lote_origen,
        cantidad_a_procesar,
        observaciones || null,
        merma_estimada != null ? Number(merma_estimada) : null,
        cantidad_estimada_congelada != null ? Number(cantidad_estimada_congelada) : null,
        id_producto_salida != null ? Number(id_producto_salida) : null,
      ]
    );
    await client.query('COMMIT');
    return r.rows[0].id_produccion;
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

/* ── EDITAR datos mientras está "En proceso" ── */
async function editar(id_produccion, { observaciones, merma_estimada, cantidad_estimada_congelada }) {
  const pR = await pool.query(
    'SELECT estado FROM produccion WHERE id_produccion = $1', [id_produccion]
  );
  if (!pR.rows[0]) throw Object.assign(new Error('Producción no encontrada.'), { status: 404 });
  if (pR.rows[0].estado !== 'En proceso') {
    throw Object.assign(
      new Error('Solo se puede editar una producción "En proceso".'), { status: 409 }
    );
  }

  const sets = [];
  const params = [];
  let idx = 1;

  if (observaciones !== undefined) {
    sets.push(`observaciones = $${idx++}`); params.push(observaciones);
  }
  if (merma_estimada !== undefined) {
    sets.push(`merma_estimada = $${idx++}`); params.push(merma_estimada);
  }
  if (cantidad_estimada_congelada !== undefined) {
    sets.push(`cantidad_estimada_congelada = $${idx++}`); params.push(cantidad_estimada_congelada);
  }
  if (sets.length === 0) {
    throw Object.assign(new Error('No hay campos para actualizar.'), { status: 400 });
  }

  params.push(id_produccion);
  await pool.query(
    `UPDATE produccion SET ${sets.join(', ')} WHERE id_produccion = $${params.length}`,
    params
  );
  return findById(id_produccion);
}

async function registrarDetalles(id_produccion, detalles) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const produccionR = await client.query(
      `SELECT estado, id_producto_salida, cantidad_a_procesar
       FROM produccion WHERE id_produccion = $1 FOR UPDATE`,
      [id_produccion]
    );
    const produccion = produccionR.rows[0];
    if (!produccion) {
      throw Object.assign(new Error('Producción no encontrada.'), { status: 404 });
    }
    if (produccion.estado !== 'En proceso') {
      throw Object.assign(
        new Error('Solo se pueden registrar detalles en una producción "En proceso".'),
        { status: 409 }
      );
    }

    const anterioresR = await client.query(
      `SELECT COALESCE(SUM(dp.cantidad_obtenida * COALESCE(p.peso_unidad_kg, 1)), 0) AS kg
       FROM detalle_produccion dp
       JOIN productos p ON p.id_producto = dp.id_producto
       WHERE dp.id_produccion = $1`,
      [id_produccion]
    );
    let kgRepresentados = Number(anterioresR.rows[0].kg);

    for (const detalle of detalles) {
      const cantidad = Number(detalle.cantidad_obtenida);
      if (!Number.isFinite(cantidad) || cantidad <= 0) {
        throw Object.assign(
          new Error('cantidad_obtenida debe ser mayor a 0.'),
          { status: 400 }
        );
      }

      const productoR = await client.query(
        `SELECT id_producto, tipo_producto, unidad_medida, peso_unidad_kg
         FROM productos
         WHERE id_producto = $1 AND estado = true`,
        [detalle.id_producto]
      );
      const producto = productoR.rows[0];
      if (!producto || producto.tipo_producto !== 'Congelada') {
        throw Object.assign(
          new Error('El producto obtenido debe ser una presentación congelada activa.'),
          { status: 400 }
        );
      }
      if (
        produccion.id_producto_salida != null &&
        Number(produccion.id_producto_salida) !== Number(detalle.id_producto)
      ) {
        throw Object.assign(
          new Error('El producto no coincide con la presentación prevista en la orden.'),
          { status: 400 }
        );
      }

      const unidad = producto.unidad_medida || 'bolsa';
      if (detalle.unidad_medida && detalle.unidad_medida !== unidad) {
        throw Object.assign(
          new Error(`La unidad seleccionada debe ser "${unidad}" para este producto.`),
          { status: 400 }
        );
      }

      const fecha = new Date(detalle.fecha_vencimiento);
      const fechaTexto = String(detalle.fecha_vencimiento).substring(0, 10);
      const hoy = new Date().toISOString().substring(0, 10);
      if (Number.isNaN(fecha.getTime()) || fechaTexto < hoy) {
        throw Object.assign(
          new Error('La fecha de vencimiento debe ser válida y no estar vencida.'),
          { status: 400 }
        );
      }

      const ubicacionR = await client.query(
        'SELECT id_ubicacion FROM ubicaciones WHERE id_ubicacion = $1 AND estado = true',
        [detalle.id_ubicacion]
      );
      if (!ubicacionR.rows[0]) {
        throw Object.assign(
          new Error('La ubicación seleccionada no existe o está inactiva.'),
          { status: 400 }
        );
      }

      const loteDuplicado = await client.query(
        'SELECT id_lote FROM lotes WHERE numero_lote = $1',
        [detalle.numero_lote]
      );
      if (loteDuplicado.rows.length > 0) {
        throw Object.assign(
          new Error(`Ya existe un lote con número "${detalle.numero_lote}".`),
          { status: 409 }
        );
      }

      const pesoUnidad = Number(producto.peso_unidad_kg) || 1;
      kgRepresentados += cantidad * pesoUnidad;
      if (kgRepresentados > Number(produccion.cantidad_a_procesar) * 1.05) {
        throw Object.assign(
          new Error('La cantidad registrada supera los kilos disponibles en la orden.'),
          { status: 400 }
        );
      }

      const detalleR = await client.query(
        `INSERT INTO detalle_produccion
           (id_produccion, id_producto, cantidad_obtenida, unidad_medida)
         VALUES ($1,$2,$3,$4) RETURNING id_detalle_produccion`,
        [id_produccion, detalle.id_producto, cantidad, unidad]
      );
      await client.query(
        `INSERT INTO lotes
           (numero_lote, id_detalle_produccion, fecha_vencimiento, tipo_empaque,
            cantidad_disponible, id_ubicacion, es_transformable)
         VALUES ($1,$2,$3,$4,$5,$6, false)`,
        [
          detalle.numero_lote,
          detalleR.rows[0].id_detalle_produccion,
          fechaTexto,
          detalle.tipo_empaque || 'Bolsa',
          cantidad,
          detalle.id_ubicacion,
        ]
      );
    }

    await client.query('COMMIT');
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

/* ── FINALIZAR producción ── */
async function finalizar(id_produccion, { merma, obtenidos }) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Bloquear la fila de producción para evitar doble finalización concurrente
    const pR = await client.query(
      'SELECT * FROM produccion WHERE id_produccion = $1 FOR UPDATE',
      [id_produccion]
    );
    const prod = pR.rows[0];
    if (!prod) {
      throw Object.assign(new Error('Producción no encontrada.'), { status: 404 });
    }
    if (prod.estado !== 'En proceso') {
      throw Object.assign(
        new Error('Solo se puede finalizar una producción "En proceso".'), { status: 409 }
      );
    }
    const detallesExistentesR = await client.query(
      'SELECT COUNT(*)::int AS cantidad FROM detalle_produccion WHERE id_produccion = $1',
      [id_produccion]
    );
    if (
      Number(detallesExistentesR.rows[0].cantidad) === 0 &&
      obtenidos.length === 0
    ) {
      throw Object.assign(
        new Error('Registre al menos un detalle antes de finalizar la producción.'),
        { status: 400 }
      );
    }
    const mermaReal = Number(merma);
    if (!Number.isFinite(mermaReal) || mermaReal < 0) {
      throw Object.assign(
        new Error('La merma no puede ser negativa.'), { status: 400 }
      );
    }
    if (mermaReal > Number(prod.cantidad_a_procesar)) {
      throw Object.assign(
        new Error('La merma no puede superar la cantidad a procesar.'), { status: 400 }
      );
    }

    // Bloquear el lote origen y revalidar stock (otro proceso pudo haberlo consumido)
    const loteR = await client.query(
      'SELECT cantidad_disponible FROM lotes WHERE id_lote = $1 FOR UPDATE',
      [prod.id_lote_origen]
    );
    if (!loteR.rows[0]) {
      throw Object.assign(new Error('Lote origen no encontrado.'), { status: 404 });
    }
    const stockActual = Number(loteR.rows[0].cantidad_disponible);
    const aDescontar  = Number(prod.cantidad_a_procesar);
    if (stockActual < aDescontar) {
      throw Object.assign(
        new Error(
          `Stock insuficiente en el lote origen (otro proceso lo consumió). ` +
          `Disponible: ${stockActual} kg, necesario: ${aDescontar} kg.`
        ),
        { status: 409 }
      );
    }

    // Descontar del lote origen
    await client.query(
      'UPDATE lotes SET cantidad_disponible = cantidad_disponible - $1 WHERE id_lote = $2',
      [aDescontar, prod.id_lote_origen]
    );

    // ── Calcular kgNetos disponibles y validar coherencia ──
    const kgNetos = aDescontar - mermaReal;

    for (const o of obtenidos) {
      if (!o.id_producto || !o.cantidad_obtenida) {
        throw Object.assign(
          new Error('Cada ítem obtenido requiere id_producto y cantidad_obtenida.'),
          { status: 400 }
        );
      }
      if (!Number.isFinite(Number(o.cantidad_obtenida)) ||
          Number(o.cantidad_obtenida) <= 0) {
        throw Object.assign(
          new Error('cantidad_obtenida debe ser mayor a 0.'), { status: 400 }
        );
      }

      // Validar fecha_vencimiento: formato válido y no pasada
      if (!o.fecha_vencimiento) {
        throw Object.assign(
          new Error('fecha_vencimiento es obligatoria para cada lote obtenido.'), { status: 400 }
        );
      }
      const fVenc = new Date(o.fecha_vencimiento);
      if (Number.isNaN(fVenc.getTime())) {
        throw Object.assign(
          new Error(`fecha_vencimiento "${o.fecha_vencimiento}" no tiene formato válido (YYYY-MM-DD).`),
          { status: 400 }
        );
      }
      // Comparar solo la parte de fecha (sin hora) para evitar falsos negativos por UTC
      const hoyStr = new Date().toISOString().substring(0, 10);
      if (o.fecha_vencimiento.substring(0, 10) < hoyStr) {
        throw Object.assign(
          new Error(`El lote "${o.numero_lote}" ya tiene fecha de vencimiento pasada (${o.fecha_vencimiento}). Los lotes deben ser vendibles.`),
          { status: 400 }
        );
      }

      const prdR = await client.query(
        'SELECT tipo_producto, unidad_medida, peso_unidad_kg FROM productos WHERE id_producto = $1',
        [o.id_producto]
      );
      if (!prdR.rows[0]) {
        throw Object.assign(
          new Error(`Producto ${o.id_producto} no encontrado.`), { status: 404 }
        );
      }
      if (prdR.rows[0].tipo_producto !== 'Congelada') {
        throw Object.assign(
          new Error(
            `El producto ${o.id_producto} es tipo "${prdR.rows[0].tipo_producto}". ` +
            `Los productos obtenidos en producción deben ser Congelada.`
          ),
          { status: 400 }
        );
      }

      const unidad         = prdR.rows[0].unidad_medida || 'bolsa';
      const pesoUnidadKg   = Number(prdR.rows[0].peso_unidad_kg) || null;
      const cantObtenida   = Number(o.cantidad_obtenida);
      if (o.unidad_medida && o.unidad_medida !== unidad) {
        throw Object.assign(
          new Error(`La unidad seleccionada debe ser "${unidad}" para este producto.`),
          { status: 400 }
        );
      }

      // Coherencia kg→bolsas: peso_total_bolsas no puede superar kgNetos * 1.05 (5% tolerancia)
      if (pesoUnidadKg && pesoUnidadKg > 0) {
        const kgRepresentados = cantObtenida * pesoUnidadKg;
        if (kgRepresentados > kgNetos * 1.05) {
          throw Object.assign(
            new Error(
              `La cantidad obtenida (${cantObtenida} ${unidad} × ${pesoUnidadKg} kg = ${kgRepresentados.toFixed(2)} kg) ` +
              `supera los kg netos procesados (${kgNetos.toFixed(2)} kg) con una tolerancia del 5%. ` +
              `Revise merma o cantidad_obtenida.`
            ),
            { status: 400 }
          );
        }
      }

      const dupL = await client.query(
        'SELECT id_lote FROM lotes WHERE numero_lote = $1', [o.numero_lote]
      );
      if (dupL.rows.length > 0) {
        throw Object.assign(
          new Error(`Ya existe un lote con número "${o.numero_lote}".`), { status: 409 }
        );
      }

      const dpR = await client.query(
        `INSERT INTO detalle_produccion
           (id_produccion, id_producto, cantidad_obtenida, unidad_medida)
         VALUES ($1,$2,$3,$4) RETURNING id_detalle_produccion`,
        [id_produccion, o.id_producto, cantObtenida, unidad]
      );
      const id_detalle_produccion = dpR.rows[0].id_detalle_produccion;

      await client.query(
        `INSERT INTO lotes
           (numero_lote, id_detalle_produccion, fecha_vencimiento, tipo_empaque,
            cantidad_disponible, id_ubicacion, es_transformable)
         VALUES ($1,$2,$3,$4,$5,$6, false)`,
        [
          o.numero_lote,
          id_detalle_produccion,
          o.fecha_vencimiento,
          o.tipo_empaque || 'Bolsa',
          cantObtenida,
          o.id_ubicacion || 1,
        ]
      );
    }

    const totalObtenidoR = await client.query(
      `SELECT COALESCE(SUM(dp.cantidad_obtenida * COALESCE(p.peso_unidad_kg, 1)), 0) AS kg
       FROM detalle_produccion dp
       JOIN productos p ON p.id_producto = dp.id_producto
       WHERE dp.id_produccion = $1`,
      [id_produccion]
    );
    if (Number(totalObtenidoR.rows[0].kg) > kgNetos * 1.05) {
      throw Object.assign(
        new Error('Los productos registrados superan los kilos netos después de la merma.'),
        { status: 400 }
      );
    }

    await client.query(
      `UPDATE produccion
       SET estado = 'Finalizada', merma = $1, fecha_finalizacion = LOCALTIMESTAMP
       WHERE id_produccion = $2`,
      [merma, id_produccion]
    );

    await client.query('COMMIT');
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

/* ── ANULAR producción ── */
async function anular(id_produccion) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const pR = await client.query(
      'SELECT estado FROM produccion WHERE id_produccion = $1 FOR UPDATE',
      [id_produccion]
    );
    const prod = pR.rows[0];
    if (!prod) {
      throw Object.assign(new Error('Producción no encontrada.'), { status: 404 });
    }
    if (prod.estado !== 'En proceso') {
      throw Object.assign(
        new Error('Solo se puede anular una producción "En proceso".'), { status: 409 }
      );
    }
    const detallesR = await client.query(
      'SELECT COUNT(*)::int AS cantidad FROM detalle_produccion WHERE id_produccion = $1',
      [id_produccion]
    );
    if (Number(detallesR.rows[0].cantidad) > 0) {
      throw Object.assign(
        new Error('No se puede anular: ya hay detalles con stock registrado. Finalice la orden.'),
        { status: 409 }
      );
    }

    await client.query(
      "UPDATE produccion SET estado = 'Anulada' WHERE id_produccion = $1",
      [id_produccion]
    );

    await client.query('COMMIT');
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

module.exports = {
  listar,
  findById,
  iniciar,
  editar,
  registrarDetalles,
  finalizar,
  anular,
};
