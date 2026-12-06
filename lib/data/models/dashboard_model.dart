import '../../domain/entities/dashboard_entity.dart';

// ── Conversiones seguras ───────────────────────────────────────────────────
double _d(dynamic v) => double.tryParse('$v') ?? 0.0;
double? _dOrNull(dynamic v) => v == null ? null : double.tryParse('$v');
int _i(dynamic v) => int.tryParse('$v') ?? 0;
String _s(dynamic v) => v == null ? '' : '$v';
DateTime? _dt(dynamic v) =>
    (v == null || '$v'.isEmpty) ? null : DateTime.tryParse('$v');

// ── Modelo de resumen ──────────────────────────────────────────────────────
class DashboardResumenModel extends DashboardResumenEntity {
  const DashboardResumenModel({
    required super.ventasDia,
    super.ventasSemana,
    required super.ventasMes,
    super.ventasAnio,
    super.desgloseTipoVenta,
    super.tendencia7dias,
    super.stockFresca,
    super.stockCongelada,
    super.produccionReciente,
    required super.ingresosMes,
    required super.costosMes,
    required super.utilidadMes,
    required super.top5Productos,
    required super.alertasStockBajo,
    required super.alertasVencimiento,
  });

  factory DashboardResumenModel.fromJson(Map<String, dynamic> j) {
    ResumenVentasEntity rv(Map<String, dynamic>? m) => ResumenVentasEntity(
      cantidad: _i(m?['cantidad']),
      importe: _d(m?['importe']),
    );

    StockTipoEntity st(Map<String, dynamic>? m) => StockTipoEntity(
      vendible: _d(m?['vendible']),
      vencido: _d(m?['vencido']),
    );

    // Desglose Detal / Mayorista
    final dt = j['desglose_tipo_venta_mes'] as Map<String, dynamic>?;
    final desglose = DesgloseTipoVentaEntity(
      detalCantidad: _i(dt?['detal_cantidad']),
      detalImporte: _d(dt?['detal_importe']),
      mayoristaCantidad: _i(dt?['mayorista_cantidad']),
      mayoristaImporte: _d(dt?['mayorista_importe']),
    );

    // Tendencia 7 días
    final tendRaw = j['tendencia_7dias'] as List<dynamic>? ?? [];
    final tendencia = tendRaw.map((e) {
      final m = e as Map<String, dynamic>;
      return PuntoTendenciaEntity(
        dia: _s(m['dia']),
        cantidad: _i(m['cantidad']),
        importe: _d(m['importe']),
      );
    }).toList();

    // Stock por tipo
    final sfRaw = j['stock_fresca'] as Map<String, dynamic>?;
    final scRaw = j['stock_congelada'] as Map<String, dynamic>?;

    // Producción reciente
    final prodRaw = j['produccion_reciente'] as List<dynamic>? ?? [];
    final produccion = prodRaw.map((e) {
      final m = e as Map<String, dynamic>;
      return ProduccionRecienteEntity(
        idProduccion: _i(m['id_produccion']),
        fechaProduccion: _dt(m['fecha_produccion']),
        estado: _s(m['estado']),
        cantidadAProcesar: _d(m['cantidad_a_procesar']),
        merma: _dOrNull(m['merma']),
        numeroLote: _s(m['numero_lote']),
        totalObtenido: _d(m['total_obtenido']),
        unidadMedida: _s(m['unidad_medida']).isEmpty
            ? 'bolsa'
            : _s(m['unidad_medida']),
      );
    }).toList();

    // Top 5
    final top5 = (j['top5_productos'] as List<dynamic>? ?? []).map((e) {
      final m = e as Map<String, dynamic>;
      return Top5ProductoEntity(
        idProducto: _i(m['id_producto']),
        nombreCategoria: _s(m['nombre_categoria']),
        tipoProducto: _s(m['tipo_producto']),
        presentacion: _s(m['presentacion']),
        unidadMedida: _s(m['unidad_medida']),
        cantidadVendida: _d(m['cantidad_vendida']),
        importeVendido: _d(m['importe_vendido']),
      );
    }).toList();

    // Alertas stock bajo
    final alertasStock = (j['alertas_stock_bajo'] as List<dynamic>? ?? []).map((
      e,
    ) {
      final m = e as Map<String, dynamic>;
      return AlertaStockEntity(
        idProducto: _i(m['id_producto']),
        nombreCategoria: _s(m['nombre_categoria']),
        tipoProducto: _s(m['tipo_producto']),
        presentacion: _s(m['presentacion']),
        unidadMedida: _s(m['unidad_medida']),
        stockVendible: _d(m['stock_vendible']),
        stockMinimo: _d(m['stock_minimo']),
      );
    }).toList();

    // Alertas vencimiento
    final alertasVenc = (j['alertas_vencimiento'] as List<dynamic>? ?? []).map((
      e,
    ) {
      final m = e as Map<String, dynamic>;
      return AlertaVencimientoEntity(
        idLote: _i(m['id_lote']),
        numeroLote: _s(m['numero_lote']),
        fechaVencimiento: _s(m['fecha_vencimiento']),
        cantidadDisponible: _d(m['cantidad_disponible']),
        diasRestantes: _i(m['dias_restantes']),
        nombreCategoria: _s(m['nombre_categoria']),
        tipoProducto: _s(m['tipo_producto']),
        nombreUbicacion: _s(m['nombre_ubicacion']),
      );
    }).toList();

    return DashboardResumenModel(
      ventasDia: rv(j['ventas_dia'] as Map<String, dynamic>?),
      ventasSemana: rv(j['ventas_semana'] as Map<String, dynamic>?),
      ventasMes: rv(j['ventas_mes'] as Map<String, dynamic>?),
      ventasAnio: rv(j['ventas_anio'] as Map<String, dynamic>?),
      desgloseTipoVenta: desglose,
      tendencia7dias: tendencia,
      stockFresca: st(sfRaw),
      stockCongelada: st(scRaw),
      produccionReciente: produccion,
      ingresosMes: _d(j['ingresos_mes']),
      costosMes: _d(j['costos_mes']),
      utilidadMes: _d(j['utilidad_mes']),
      top5Productos: top5,
      alertasStockBajo: alertasStock,
      alertasVencimiento: alertasVenc,
    );
  }
}

// ── Modelo de reporte por rango ────────────────────────────────────────────
class ReporteVentasModel {
  final String desde;
  final String hasta;
  final String agrupacion;
  final List<PeriodoVentas> periodos;
  final TotalesReporte totales;

  const ReporteVentasModel({
    required this.desde,
    required this.hasta,
    required this.agrupacion,
    required this.periodos,
    required this.totales,
  });

  factory ReporteVentasModel.fromJson(Map<String, dynamic> j) {
    final periodos = (j['periodos'] as List<dynamic>? ?? []).map((e) {
      final m = e as Map<String, dynamic>;
      return PeriodoVentas(
        periodo: _s(m['periodo']),
        cantidadVentas: _i(m['cantidad_ventas']),
        importeTotal: _d(m['importe_total']),
        ventasDetal: _i(m['ventas_detal']),
        ventasMayorista: _i(m['ventas_mayorista']),
      );
    }).toList();

    final t = j['totales'] as Map<String, dynamic>? ?? {};
    return ReporteVentasModel(
      desde: _s(j['desde']),
      hasta: _s(j['hasta']),
      agrupacion: _s(j['agrupacion']).isEmpty ? 'diaria' : _s(j['agrupacion']),
      periodos: periodos,
      totales: TotalesReporte(
        totalVentas: _i(t['total_ventas']),
        totalImporte: _d(t['total_importe']),
        totalDetal: _i(t['total_detal']),
        totalMayorista: _i(t['total_mayorista']),
      ),
    );
  }
}

class PeriodoVentas {
  final String periodo;
  final int cantidadVentas;
  final double importeTotal;
  final int ventasDetal;
  final int ventasMayorista;

  const PeriodoVentas({
    required this.periodo,
    required this.cantidadVentas,
    required this.importeTotal,
    required this.ventasDetal,
    required this.ventasMayorista,
  });
}

class TotalesReporte {
  final int totalVentas;
  final double totalImporte;
  final int totalDetal;
  final int totalMayorista;

  const TotalesReporte({
    required this.totalVentas,
    required this.totalImporte,
    required this.totalDetal,
    required this.totalMayorista,
  });
}
