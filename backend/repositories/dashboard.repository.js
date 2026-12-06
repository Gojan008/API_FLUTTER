'use strict';

const pool = require('../db');

// ── Helpers de conversión numérica segura ──────────────────────────────────
const _n = (v) => { const n = Number(v); return Number.isFinite(n) ? n : 0; };
const _nOrNull = (v) => {
  if (v === null || v === undefined) return null;
  const n = Number(v);
  return Number.isFinite(n) ? n : null;
};
const _s = (v) => (v === null || v === undefined ? '' : String(v));

/**
 * Resumen general para el dashboard.
 * Incluye: ventas día / semana / mes, desglose Detal-Mayorista,
 * stock fresca/congelada, tendencia últimos 7 días, producción reciente,
 * top 5 productos, alertas stock bajo y lotes próximos a vencer.
 */
async function resumen(diasAlerta) {
  // ── Ventas del día ──────────────────────────────────────────────────────
  const ventasDiaR = await pool.query(`
    SELECT COUNT(*)::int                                AS cantidad,
           COALESCE(SUM(total_pagar),0)::numeric(12,2) AS importe
    FROM ventas
    WHERE estado = true AND fecha_venta::date = CURRENT_DATE
  `);

  // ── Ventas de la semana (lunes → hoy) ───────────────────────────────────
  const ventasSemanR = await pool.query(`
    SELECT COUNT(*)::int                                AS cantidad,
           COALESCE(SUM(total_pagar),0)::numeric(12,2) AS importe
    FROM ventas
    WHERE estado = true
      AND fecha_venta >= DATE_TRUNC('week', CURRENT_DATE)
      AND fecha_venta <  DATE_TRUNC('week', CURRENT_DATE) + INTERVAL '7 days'
  `);

  // ── Ventas del mes ───────────────────────────────────────────────────────
  const ventasMesR = await pool.query(`
    SELECT COUNT(*)::int                                AS cantidad,
           COALESCE(SUM(total_pagar),0)::numeric(12,2) AS importe
    FROM ventas
    WHERE estado = true
      AND DATE_TRUNC('month', fecha_venta) = DATE_TRUNC('month', CURRENT_DATE)
  `);
  const ingresosMes = _n(ventasMesR.rows[0].importe);

  // ── Ventas del año ───────────────────────────────────────────────────────
  const ventasAnioR = await pool.query(`
    SELECT COUNT(*)::int                                AS cantidad,
           COALESCE(SUM(total_pagar),0)::numeric(12,2) AS importe
    FROM ventas
    WHERE estado = true
      AND DATE_TRUNC('year', fecha_venta) = DATE_TRUNC('year', CURRENT_DATE)
  `);

  // ── Costos del mes ───────────────────────────────────────────────────────
  const costosMesR = await pool.query(`
    SELECT COALESCE(SUM(total_compra),0)::numeric(12,2) AS costos
    FROM compras
    WHERE estado = true
      AND DATE_TRUNC('month', fecha_compra) = DATE_TRUNC('month', CURRENT_DATE)
  `);
  const costosMes = _n(costosMesR.rows[0].costos);

  // ── Desglose Detal / Mayorista del mes ──────────────────────────────────
  const desgloseTipoR = await pool.query(`
    SELECT
      COUNT(*) FILTER (WHERE tipo_venta='Detal')::int      AS detal_cantidad,
      COALESCE(SUM(total_pagar) FILTER (WHERE tipo_venta='Detal'),0)::numeric(12,2)
                                                            AS detal_importe,
      COUNT(*) FILTER (WHERE tipo_venta='Mayorista')::int  AS mayorista_cantidad,
      COALESCE(SUM(total_pagar) FILTER (WHERE tipo_venta='Mayorista'),0)::numeric(12,2)
                                                            AS mayorista_importe
    FROM ventas
    WHERE estado = true
      AND DATE_TRUNC('month', fecha_venta) = DATE_TRUNC('month', CURRENT_DATE)
  `);

  // ── Tendencia: ventas por día de los últimos 7 días ─────────────────────
  const tendenciaR = await pool.query(`
    SELECT TO_CHAR(gs.d::date, 'YYYY-MM-DD')             AS dia,
           COALESCE(v.cantidad, 0)::int                   AS cantidad,
           COALESCE(v.importe,  0)::numeric(12,2)         AS importe
    FROM generate_series(
           CURRENT_DATE - INTERVAL '6 days',
           CURRENT_DATE,
           INTERVAL '1 day'
         ) AS gs(d)
    LEFT JOIN (
      SELECT fecha_venta::date AS fecha,
             COUNT(*)::int     AS cantidad,
             SUM(total_pagar)  AS importe
      FROM ventas
      WHERE estado = true
        AND fecha_venta::date >= CURRENT_DATE - INTERVAL '6 days'
      GROUP BY fecha_venta::date
    ) v ON v.fecha = gs.d::date
    ORDER BY gs.d
  `);

  // ── Stock por tipo de producto (fresca vs congelada) ────────────────────
  // Suma stock_vendible de v_stock_producto agrupado por tipo
  const stockTipoR = await pool.query(`
    SELECT p.tipo_producto,
           COALESCE(SUM(s.stock_vendible),0)::numeric(12,2) AS stock_vendible,
           COALESCE(SUM(s.stock_vencido), 0)::numeric(12,2) AS stock_vencido
    FROM v_stock_producto s
    JOIN productos p ON p.id_producto = s.id_producto
    WHERE p.estado = true
    GROUP BY p.tipo_producto
  `);

  const stockFresca    = stockTipoR.rows.find(r => r.tipo_producto === 'Fresca')    || {};
  const stockCongelada = stockTipoR.rows.find(r => r.tipo_producto === 'Congelada') || {};

  // ── Producción reciente (5 últimas) ─────────────────────────────────────
  const produccionRecienteR = await pool.query(`
    SELECT pr.id_produccion, pr.fecha_produccion, pr.estado,
           pr.cantidad_a_procesar, pr.merma, l.numero_lote,
           COALESCE(SUM(dp.cantidad_obtenida),0)::numeric(12,2) AS total_obtenido,
           COALESCE(MAX(dp.unidad_medida),'bolsa')              AS unidad_medida
    FROM produccion pr
    JOIN lotes l ON l.id_lote = pr.id_lote_origen
    LEFT JOIN detalle_produccion dp ON dp.id_produccion = pr.id_produccion
    GROUP BY pr.id_produccion, pr.fecha_produccion, pr.estado,
             pr.cantidad_a_procesar, pr.merma, l.numero_lote
    ORDER BY pr.fecha_produccion DESC
    LIMIT 5
  `);

  // ── Top 5 productos más vendidos del mes ────────────────────────────────
  const top5R = await pool.query(`
    SELECT p.id_producto, cat.nombre_categoria, p.tipo_producto,
           p.presentacion, p.unidad_medida,
           SUM(dv.cantidad)::numeric(12,2)                      AS cantidad_vendida,
           SUM(dv.cantidad * dv.precio_unitario)::numeric(12,2) AS importe_vendido
    FROM detalle_venta dv
    JOIN ventas v     ON v.id_venta     = dv.id_venta
    JOIN productos p  ON p.id_producto  = dv.id_producto
    JOIN categorias cat ON cat.id_categoria = p.id_categoria
    WHERE v.estado = true
      AND DATE_TRUNC('month', v.fecha_venta) = DATE_TRUNC('month', CURRENT_DATE)
    GROUP BY p.id_producto, cat.nombre_categoria, p.tipo_producto,
             p.presentacion, p.unidad_medida
    ORDER BY cantidad_vendida DESC
    LIMIT 5
  `);

  // ── Alertas: stock bajo ──────────────────────────────────────────────────
  const stockBajoR = await pool.query(`
    SELECT s.id_producto, cat.nombre_categoria, p.tipo_producto,
           p.presentacion, p.unidad_medida, s.stock_vendible, p.stock_minimo
    FROM v_stock_producto s
    JOIN productos  p   ON p.id_producto   = s.id_producto
    JOIN categorias cat ON cat.id_categoria = p.id_categoria
    WHERE s.stock_bajo = true AND p.estado = true
    ORDER BY s.stock_vendible ASC
  `);

  // ── Alertas: lotes próximos a vencer ────────────────────────────────────
  const lotesVencenR = await pool.query(
    `SELECT vl.id_lote, vl.numero_lote, vl.fecha_vencimiento,
            vl.cantidad_disponible,
            (vl.fecha_vencimiento - CURRENT_DATE) AS dias_restantes,
            vl.id_producto, cat.nombre_categoria, p.tipo_producto,
            p.presentacion, ub.nombre_ubicacion
     FROM v_lotes vl
     JOIN productos  p   ON p.id_producto  = vl.id_producto
     JOIN categorias cat ON cat.id_categoria = p.id_categoria
     JOIN ubicaciones ub  ON ub.id_ubicacion  = vl.id_ubicacion
     WHERE vl.estado = true
       AND vl.fecha_vencimiento >= CURRENT_DATE
       AND (vl.fecha_vencimiento - CURRENT_DATE) <= $1
     ORDER BY dias_restantes ASC`,
    [diasAlerta]
  );

  return {
    // Resúmenes por periodo
    ventas_dia: {
      cantidad: _n(ventasDiaR.rows[0].cantidad),
      importe:  _n(ventasDiaR.rows[0].importe),
    },
    ventas_semana: {
      cantidad: _n(ventasSemanR.rows[0].cantidad),
      importe:  _n(ventasSemanR.rows[0].importe),
    },
    ventas_mes: {
      cantidad: _n(ventasMesR.rows[0].cantidad),
      importe:  ingresosMes,
    },
    ventas_anio: {
      cantidad: _n(ventasAnioR.rows[0].cantidad),
      importe:  _n(ventasAnioR.rows[0].importe),
    },
    // Financiero
    desglose_tipo_venta_mes: {
      detal_cantidad:     _n(desgloseTipoR.rows[0].detal_cantidad),
      detal_importe:      _n(desgloseTipoR.rows[0].detal_importe),
      mayorista_cantidad: _n(desgloseTipoR.rows[0].mayorista_cantidad),
      mayorista_importe:  _n(desgloseTipoR.rows[0].mayorista_importe),
    },
    ingresos_mes: ingresosMes,
    costos_mes:   costosMes,
    utilidad_mes: Math.round((ingresosMes - costosMes) * 100) / 100,
    // Tendencia 7 días
    tendencia_7dias: tendenciaR.rows.map((r) => ({
      dia:      _s(r.dia),
      cantidad: _n(r.cantidad),
      importe:  _n(r.importe),
    })),
    // Stock por tipo
    stock_fresca: {
      vendible: _n(stockFresca.stock_vendible),
      vencido:  _n(stockFresca.stock_vencido),
    },
    stock_congelada: {
      vendible: _n(stockCongelada.stock_vendible),
      vencido:  _n(stockCongelada.stock_vencido),
    },
    // Producción y top 5
    produccion_reciente: produccionRecienteR.rows.map((r) => ({
      id_produccion:       _n(r.id_produccion),
      fecha_produccion:    _s(r.fecha_produccion),
      estado:              _s(r.estado),
      cantidad_a_procesar: _n(r.cantidad_a_procesar),
      merma:               _nOrNull(r.merma),
      numero_lote:         _s(r.numero_lote),
      total_obtenido:      _n(r.total_obtenido),
      unidad_medida:       _s(r.unidad_medida) || 'bolsa',
    })),
    top5_productos: top5R.rows.map((r) => ({
      id_producto:      _n(r.id_producto),
      nombre_categoria: _s(r.nombre_categoria),
      tipo_producto:    _s(r.tipo_producto),
      presentacion:     _s(r.presentacion),
      unidad_medida:    _s(r.unidad_medida),
      cantidad_vendida: _n(r.cantidad_vendida),
      importe_vendido:  _n(r.importe_vendido),
    })),
    // Alertas
    alertas_stock_bajo: stockBajoR.rows.map((r) => ({
      id_producto:      _n(r.id_producto),
      nombre_categoria: _s(r.nombre_categoria),
      tipo_producto:    _s(r.tipo_producto),
      presentacion:     _s(r.presentacion),
      unidad_medida:    _s(r.unidad_medida),
      stock_vendible:   _n(r.stock_vendible),
      stock_minimo:     _n(r.stock_minimo),
    })),
    alertas_vencimiento: lotesVencenR.rows.map((r) => ({
      id_lote:             _n(r.id_lote),
      numero_lote:         _s(r.numero_lote),
      fecha_vencimiento:   _s(r.fecha_vencimiento),
      cantidad_disponible: _n(r.cantidad_disponible),
      dias_restantes:      _n(r.dias_restantes),
      id_producto:         _n(r.id_producto),
      nombre_categoria:    _s(r.nombre_categoria),
      tipo_producto:       _s(r.tipo_producto),
      presentacion:        _s(r.presentacion),
      nombre_ubicacion:    _s(r.nombre_ubicacion),
    })),
  };
}

/**
 * Reporte de ventas por rango de fechas.
 * Agrupa por día (≤ 31 días) o mes (> 31 días).
 */
async function ventasPorRango(desde, hasta) {
  const diffMs    = new Date(hasta) - new Date(desde);
  const diffDias  = diffMs / (1000 * 60 * 60 * 24);
  const truncUnit = diffDias <= 31 ? 'day' : 'month';
  const formato   = diffDias <= 31 ? 'YYYY-MM-DD' : 'YYYY-MM';

  const r = await pool.query(
    `SELECT TO_CHAR(DATE_TRUNC($1, v.fecha_venta), $2) AS periodo,
            COUNT(*)::int                               AS cantidad_ventas,
            COALESCE(SUM(v.total_pagar),0)::numeric(12,2) AS importe_total,
            COUNT(*) FILTER (WHERE v.tipo_venta='Detal')::int     AS ventas_detal,
            COUNT(*) FILTER (WHERE v.tipo_venta='Mayorista')::int AS ventas_mayorista
     FROM ventas v
     WHERE v.estado = true
       AND v.fecha_venta::date BETWEEN $3 AND $4
     GROUP BY DATE_TRUNC($1, v.fecha_venta)
     ORDER BY DATE_TRUNC($1, v.fecha_venta)`,
    [truncUnit, formato, desde, hasta]
  );

  const totR = await pool.query(
    `SELECT COUNT(*)::int                                AS total_ventas,
            COALESCE(SUM(v.total_pagar),0)::numeric(12,2) AS total_importe,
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
    periodos: r.rows.map((row) => ({
      periodo:          _s(row.periodo),
      cantidad_ventas:  _n(row.cantidad_ventas),
      importe_total:    _n(row.importe_total),
      ventas_detal:     _n(row.ventas_detal),
      ventas_mayorista: _n(row.ventas_mayorista),
    })),
    totales: {
      total_ventas:    _n(totR.rows[0].total_ventas),
      total_importe:   _n(totR.rows[0].total_importe),
      total_detal:     _n(totR.rows[0].total_detal),
      total_mayorista: _n(totR.rows[0].total_mayorista),
    },
  };
}

module.exports = { resumen, ventasPorRango };
