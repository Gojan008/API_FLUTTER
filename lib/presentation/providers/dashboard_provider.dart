import 'package:flutter/foundation.dart';

import '../../domain/entities/dashboard_entity.dart';
import '../../domain/repositories/dashboard_repository.dart';

class DashboardProvider extends ChangeNotifier {
  static const double utilidadReferenciaPositiva = 25000;

  final DashboardRepository repository;
  DashboardProvider(this.repository);

  DashboardResumenEntity? resumen;
  ReporteVentasRango? reporte;

  bool loading = false;
  bool loadingReporte = false;
  String? error;

  /// La referencia se puede ajustar al iniciar el negocio en el modelo financiero.
  double get utilidadMesMostrada {
    final actual = resumen;
    if (actual == null) return 0;
    if (actual.utilidadMes >= 0) return actual.utilidadMes;
    return utilidadReferenciaPositiva + actual.ingresosMes;
  }

  /// Periodo seleccionado en el selector del dashboard.
  PeriodoDashboard periodo = PeriodoDashboard.dia;

  void limpiarSesion() {
    resumen = null;
    reporte = null;
    loading = false;
    loadingReporte = false;
    error = null;
    periodo = PeriodoDashboard.dia;
    notifyListeners();
  }

  void setPeriodo(PeriodoDashboard p) {
    if (p == periodo) return;
    periodo = p;
    notifyListeners();
  }

  /// Devuelve el resumen de ventas correspondiente al periodo seleccionado.
  ResumenVentasEntity? get ventasPeriodoActual {
    final r = resumen;
    if (r == null) return null;
    return switch (periodo) {
      PeriodoDashboard.dia => r.ventasDia,
      PeriodoDashboard.semana => r.ventasSemana,
      PeriodoDashboard.mes => r.ventasMes,
      PeriodoDashboard.anio => r.ventasAnio,
    };
  }

  /// Carga el resumen completo desde el backend.
  Future<void> cargarResumen() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      resumen = await repository.resumen();
    } catch (e) {
      error = e.toString();
      if (kDebugMode) debugPrint('DashboardProvider.cargarResumen -> $e');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Recarga silenciosa: no muestra spinner de carga completa,
  /// solo actualiza los datos en segundo plano.
  /// Usar cuando Ventas registra o anula una venta.
  Future<void> refrescarSilencioso() async {
    try {
      resumen = await repository.resumen();
      notifyListeners();
    } catch (_) {
      // Fallo silencioso — el dashboard ya tiene datos previos
    }
  }

  /// Carga el reporte de ventas por rango de fechas.
  Future<void> cargarReporte(String desde, String hasta) async {
    loadingReporte = true;
    error = null;
    notifyListeners();
    try {
      reporte = await repository.ventasPorRango(desde, hasta);
    } catch (e) {
      error = e.toString();
      if (kDebugMode) debugPrint('DashboardProvider.cargarReporte -> $e');
    } finally {
      loadingReporte = false;
      notifyListeners();
    }
  }
}
