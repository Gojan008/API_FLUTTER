import 'package:flutter/foundation.dart';

import '../../domain/entities/produccion_entity.dart';
import '../../domain/repositories/produccion_repository.dart';

class ProduccionProvider extends ChangeNotifier {
  final ProduccionRepository repository;
  ProduccionProvider(this.repository);
  List<ProduccionEntity> producciones = [];
  bool loading = false;
  String? error;

  Future<void> cargar({String busqueda = '', String? estado}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      producciones = await repository.listar(
        busqueda: busqueda,
        estado: estado,
      );
    } catch (e) {
      error = e.toString();
      if (kDebugMode) debugPrint('ProduccionProvider.cargar -> $e');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> iniciar(Map<String, dynamic> datos) async {
    error = null;
    try {
      final p = await repository.iniciar(datos);
      producciones.insert(0, p);
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> editar(int id, Map<String, dynamic> datos) async {
    error = null;
    try {
      final p = await repository.editar(id, datos);
      _reemplazar(id, p);
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> registrarDetalles(int id, Map<String, dynamic> datos) async {
    if (loading) return false;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final p = await repository.registrarDetalles(id, datos);
      _reemplazar(id, p);
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> finalizar(int id, Map<String, dynamic> datos) async {
    error = null;
    try {
      final p = await repository.finalizar(id, datos);
      _reemplazar(id, p);
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> anular(int id) async {
    error = null;
    try {
      final p = await repository.anular(id);
      _reemplazar(id, p);
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void _reemplazar(int id, ProduccionEntity p) {
    final i = producciones.indexWhere((x) => x.idProduccion == id);
    if (i != -1) producciones[i] = p;
  }
}
