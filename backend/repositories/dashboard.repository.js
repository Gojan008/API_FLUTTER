'use strict';

const pool = require('../db');

/**
 * Resumen general para el dashboard:
 *  - Ventas del día y del mes (totales e importes)
 *  - Ingresos del mes (sum ventas) vs costos del mes (sum compras)
 *  - Top 5 productos más vendidos en el mes (por cantidad)
 *  - Alertas: productos con stock_bajo=true
 *  - Alertas: lotes activos que vencen en <= DIAS_ALERTA días
 */
async function resumen(diasAlerta) {
  // ── Ventas del día ──
  const ventasDiaR = await pool.query(`
    SELECT
      COUNT(*)                                      AS cantidad,
      COALESCE(SUM(total_pagar), 0)::numeric(12,2) AS importe
    FROM ventas
    WHERE estado = true
      AND fecha_venta::date = CURRENT_DATE
  `);

  // ── Ventas del mes ──
  const ventasMesR = await pool.query(`
    SELECT
      COUNT(*)                                      AS cantidad,
      COALESCE(SUM(total_pagar), 0)::numeric(12,2) AS importe
    FROM ventas
    WHERE estado = true
      AND DATE_TRUNC('month', fecha_venta) = DATE_TRUNC('month', CURRENT_DATE)
  `);

  // ── Ingresos del mes (ventas activas) vs costo de lotes ingresados en el mes ──
  const ingresosMesR = await pool.query(`
    SELECT COALESCE(SUM(v.total_pagar), 0)::numeric(12,2) AS ingresos
    FROM ventas v
    WHERE v.estado = true
      AND DATE_TRUNC('month', v.fecha_venta) = DATE_TRUNC('month', CURRENT_DATE)
  `);

  const costosMesR = await pool.query(`
    SELECT COALESCE(SUM(c.total_compra), 0)::numeric(12,2) AS costos
    FROM compras c
    WHERE c.estado = true
      AND DATE_TRUNC('month', c.fecha_compra) = DATE_TRUNC('month', CURRENT_DATE)
  `);

  // ── Top 5 productos más vendidos en el mes (por cantidad) ──
  const top5R = await pool.query(`
    SELECT
      p.id_producto,
      cat.nombre_categoria,
      p.tipo_producto,
      p.presentacion,
      p.unidad_medida,
      SUM(dv.cantidad)::numeric(12,2) AS cantidad_vendida,
      SUM(dv.cantidad * dv.precio_unitario)::numeric(12,2) AS importe_vendido
    FROM detalle_venta dv
    JOIN ventas    v   ON v.id_venta    = dv.id_venta
    JOIN productos p   ON p.id_producto = dv.id_producto
    JOIN categorias cat ON cat.id_categoria = p.id_categoria
    WHERE v.estado = true
      AND DATE_TRUNC('month', v.fecha_venta) = DATE_TRUNC('month', CURRENT_DATE)
    GROUP BY p.id_producto, cat.nombre_categoria, p.tipo_producto, p.presentacion, p.unidad_medida
    ORDER BY cantidad_vendida DESC
    LIMIT 5
  `);

  // ── Alertas: stock bajo ──
  const stockBajoR = await pool.query(`
    SELECT
      s.id_producto,
      cat.nombre_categoria,
      p.tipo_producto,
      p.presentacion,
      p.unidad_medida,
      s.stock_vendible,
      p.stock_minimo
    FROM v_stock_producto s
    JOIN productos  p   ON p.id_producto   = s.id_producto
    JOIN categorias cat ON cat.id_categoria = p.id_categoria
    WHERE s.stock_bajo = true
      AND p.estado = true
    ORDER BY s.stock_vendible ASC
  `);

  // ── Alertas: lotes próximos a vencer ──
  const lotesVencenR = await pool.query(
    `SELECT
       l.id_lote,
       l.numero_lote,
       l.fecha_vencimiento,
       l.cantidad_disponible,
       (l.fecha_vencimiento - CURRENT_DATE) AS dias_restantes,
       p.id_producto,
       cat.nombre_categoria,
       p.tipo_producto,
       p.presentacion,
       ub.nombre_ubicacion
     FROM lotes l
     JOIN detalle_compra dc      ON dc.id_detalle_compra = l.id_detalle_compra
     JOIN productos p            ON p.id_producto = dc.id_producto
     JOIN categorias cat         ON cat.id_categoria = p.id_categoria
     JOIN ubicaciones ub         ON ub.id_ubicacion = l.id_ubicacion
     WHERE l.estado = true
       AND l.fecha_vencimiento >= CURRENT_DATE
       AND (l.fecha_vencimiento - CURRENT_DATE) <= $1
     UNION
     SELECT
       l.id_lote,
       l.numero_lote,
       l.fecha_vencimiento,
       l.cantidad_disponible,
       (l.fecha_vencimiento - CURRENT_DATE) AS dias_restantes,
       p.id_producto,
       cat.nombre_categoria,
       p.tipo_producto,
       p.presentacion,
       ub.nombre_ubicacion
     FROM lotes l
     JOIN detalle_produccion dp  ON dp.id_detalle_produccion = l.id_detalle_produccion
     JOIN productos p            ON p.id_producto = dp.id_producto
     JOIN categorias cat         ON cat.id_categoria = p.id_categoria
     JOIN ubicaciones ub         ON ub.id_ubicacion = l.id_ubicacion
     WHERE l.estado = true
       AND l.fecha_vencimiento >= CURRENT_DATE
       AND (l.fecha_vencimiento - CURRENT_DATE) <= $1
     ORDER BY dias_restantes ASC`,
    [diasAlerta]
  );

  // ── Desglose por tipo de venta del mes ──
  const desgloseTipoR = await pool.query(`
    SELECT
      COUNT(*) FILTER (WHERE tipo_venta = 'Detal')::int AS detal_cantidad,
      COALESCE(SUM(total_pagar) FILTER (WHERE tipo_venta = 'Detal'), 0)::numeric(12,2) AS detal_importe,
      COUNT(*) FILTER (WHERE tipo_venta = 'Mayorista')::int AS mayorista_cantidad,
      COALESCE(SUM(total_pagar) FILTER (WHERE tipo_venta = 'Mayorista'), 0)::numeric(12,2) AS mayorista_importe
    FROM ventas
    WHERE estado = true
      AND DATE_TRUNC('month', fecha_venta) = DATE_TRUNC('month', CURRENT_DATE)
  `);

  // ── Producción reciente ──
  const produccionRecienteR = await pool.query(`
    SELECT
      pr.id_produccion,
      pr.fecha_produccion,
      pr.estado,
      pr.cantidad_a_procesar,
      pr.merma,
      l.numero_lote,
      COALESCE(SUM(dp.cantidad_obtenida), 0)::numeric(12,2) AS total_obtenido,
      COALESCE(MAX(dp.unidad_medida), 'bolsa') AS unidad_medida
    FROM produccion pr
    JOIN lotes l ON l.id_lote = pr.id_lote_origen
    LEFT JOIN detalle_produccion dp ON dp.id_produccion = pr.id_produccion
    GROUP BY pr.id_produccion, pr.fecha_produccion, pr.estado, pr.cantidad_a_procesar, pr.merma, l.numero_lote
    ORDER BY pr.fecha_produccion DESC
    LIMIT 5
  `);

  return {
    ventas_dia: {
      cantidad: Number(ventasDiaR.rows[0].cantidad),
      importe:  Number(ventasDiaR.rows[0].importe),
    },
    ventas_mes: {
      cantidad: Number(ventasMesR.rows[0].cantidad),
      importe:  Number(ventasMesR.rows[0].importe),
    },
    desglose_tipo_venta_mes: {
      detal_cantidad: Number(desgloseTipoR.rows[0].detal_cantidad),
      detal_importe: Number(desgloseTipoR.rows[0].detal_importe),
      mayorista_cantidad: Number(desgloseTipoR.rows[0].mayorista_cantidad),
      mayorista_importe: Number(desgloseTipoR.rows[0].mayorista_importe),
    },
    produccion_reciente: produccionRecienteR.rows,
    ingresos_mes: Number(ingresosMesR.rows[0].ingresos),
    costos_mes:   Number(costosMesR.rows[0].costos),
    utilidad_mes: Math.round(
      (Number(ingresosMesR.rows[0].ingresos) - Number(costosMesR.rows[0].costos)) * 100
    ) / 100,
    top5_productos:    top5R.rows,
    alertas_stock_bajo: stockBajoR.rows,
    alertas_vencimiento: lotesVencenR.rows,
  };
}

/**
 * Reporte de ventas por rango de fechas.
 * Agrupa por día o mes según el rango.
 */
async function ventasPorRango(desde, hasta) {
  // Si el rango es <= 31 días → agrupación diaria; si no → mensual
  const diffMs   = new Date(hasta) - new Date(desde);
  const diffDias = diffMs / (1000 * 60 * 60 * 24);
  const truncUnit = diffDias <= 31 ? 'day' : 'month';
  const formato   = diffDias <= 31 ? 'YYYY-MM-DD' : 'YYYY-MM';

  const r = await pool.query(
    `SELECT
       TO_CHAR(DATE_TRUNC($1, v.fecha_venta), $2)  AS periodo,
       COUNT(*)::int                                AS cantidad_ventas,
       COALESCE(SUM(v.total_pagar), 0)::numeric(12,2) AS importe_total,
       COUNT(*) FILTER (WHERE v.tipo_venta = 'Detal')::int      AS ventas_detal,
       COUNT(*) FILTER (WHERE v.tipo_venta = 'Mayorista')::int  AS ventas_mayorista
     FROM ventas v
     WHERE v.estado = true
       AND v.fecha_venta::date BETWEEN $3 AND $4
     GROUP BY DATE_TRUNC($1, v.fecha_venta)
     ORDER BY DATE_TRUNC($1, v.fecha_venta)`,
    [truncUnit, formato, desde, hasta]
  );

  // Totales del período
  const totR = await pool.query(
    `SELECT
       COUNT(*)::int                                AS total_ventas,
       COALESCE(SUM(v.total_pagar), 0)::numeric(12,2) AS total_importe,
       COUNT(*) FILTER (WHERE v.tipo_venta='Detal')::int     AS total_detal,
       COUNT(*) FILTER (WHERE v.tipo_venta='Mayorista')::int AS total_mayorista
     FROM ventas v
     WHERE v.estado = true
       AND v.fecha_venta::date BETWEEN $1 AND $2`,
    [desde, hasta]
  );

  return {
    desde,
    hasta,
    agrupacion: truncUnit === 'day' ? 'diaria' : 'mensual',
    periodos:   r.rows,
    totales:    totR.rows[0],
  };
}

module.exports = { resumen, ventasPorRango };
