import 'package:flutter/foundation.dart';
import '../../domain/entities/dashboard_entity.dart';
import '../../domain/repositories/dashboard_repository.dart';

class DashboardProvider extends ChangeNotifier {
  final DashboardRepository repository;
  DashboardProvider(this.repository);

  DashboardResumenEntity? resumen;
  Map<String, dynamic>? reporte;
  bool loading = false;
  String? error;

  Future<void> cargarResumen() async {
    loading = true; error = null; notifyListeners();
    try {
      resumen = await repository.resumen();
    } catch (e) {
      error = e.toString();
      if (kDebugMode) debugPrint('DashboardProvider -> $e');
    } finally { loading = false; notifyListeners(); }
  }

  Future<void> cargarReporte(String desde, String hasta) async {
    loading = true; error = null; notifyListeners();
    try {
      reporte = await repository.ventasPorRango(desde, hasta);
    } catch (e) {
      error = e.toString();
    } finally { loading = false; notifyListeners(); }
  }
}
