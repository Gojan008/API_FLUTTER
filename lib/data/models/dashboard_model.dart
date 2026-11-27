import '../../domain/entities/dashboard_entity.dart';

double _d(dynamic v) => double.tryParse('$v') ?? 0.0;

class DashboardResumenModel extends DashboardResumenEntity {
  const DashboardResumenModel({
    required super.ventasDia,
    required super.ventasMes,
    required super.ingresosMes,
    required super.costosMes,
    required super.utilidadMes,
    required super.top5Productos,
    required super.alertasStockBajo,
    required super.alertasVencimiento,
  });

  factory DashboardResumenModel.fromJson(Map<String, dynamic> j) {
    ResumenVentasEntity rv(Map<String, dynamic> m) => ResumenVentasEntity(
      cantidad: m['cantidad'] as int? ?? 0,
      importe: _d(m['importe']),
    );

    final top5 = (j['top5_productos'] as List<dynamic>? ?? []).map((e) {
      final m = e as Map<String, dynamic>;
      return Top5ProductoEntity(
        idProducto: m['id_producto'] as int,
        nombreCategoria: m['nombre_categoria'] as String,
        tipoProducto: m['tipo_producto'] as String,
        presentacion: m['presentacion'] as String,
        unidadMedida: m['unidad_medida'] as String,
        cantidadVendida: _d(m['cantidad_vendida']),
        importeVendido: _d(m['importe_vendido']),
      );
    }).toList();

    final alertasStock = (j['alertas_stock_bajo'] as List<dynamic>? ?? []).map((
      e,
    ) {
      final m = e as Map<String, dynamic>;
      return AlertaStockEntity(
        idProducto: m['id_producto'] as int,
        nombreCategoria: m['nombre_categoria'] as String,
        tipoProducto: m['tipo_producto'] as String,
        presentacion: m['presentacion'] as String,
        unidadMedida: m['unidad_medida'] as String,
        stockVendible: _d(m['stock_vendible']),
        stockMinimo: _d(m['stock_minimo']),
      );
    }).toList();

    final alertasVenc = (j['alertas_vencimiento'] as List<dynamic>? ?? []).map((
      e,
    ) {
      final m = e as Map<String, dynamic>;
      return AlertaVencimientoEntity(
        idLote: m['id_lote'] as int,
        numeroLote: m['numero_lote'] as String,
        fechaVencimiento: m['fecha_vencimiento'] as String,
        cantidadDisponible: _d(m['cantidad_disponible']),
        diasRestantes: m['dias_restantes'] as int? ?? 0,
        nombreCategoria: m['nombre_categoria'] as String,
        tipoProducto: m['tipo_producto'] as String,
        nombreUbicacion: m['nombre_ubicacion'] as String,
      );
    }).toList();

    return DashboardResumenModel(
      ventasDia: rv(j['ventas_dia'] as Map<String, dynamic>),
      ventasMes: rv(j['ventas_mes'] as Map<String, dynamic>),
      ingresosMes: _d(j['ingresos_mes']),
      costosMes: _d(j['costos_mes']),
      utilidadMes: _d(j['utilidad_mes']),
      top5Productos: top5,
      alertasStockBajo: alertasStock,
      alertasVencimiento: alertasVenc,
    );
  }
}
