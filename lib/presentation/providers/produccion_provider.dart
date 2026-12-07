import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/produccion_entity.dart';
import '../../domain/repositories/produccion_repository.dart';

class ProduccionProvider extends ChangeNotifier {
  final ProduccionRepository repository;
  ProduccionProvider(this.repository);
  List<ProduccionEntity> producciones = [];
  bool loading = false;
  bool hasLoaded = false;
  String? error;
  int _cargaActual = 0;

  void limpiarSesion() {
    _cargaActual++;
    producciones = [];
    loading = false;
    hasLoaded = false;
    error = null;
    notifyListeners();
  }

  Future<void> cargar({String busqueda = '', String? estado}) async {
    final carga = ++_cargaActual;
    await Future<void>.microtask(() {});
    if (carga != _cargaActual) return;

    loading = true;
    error = null;
    notifyListeners();
    try {
      final resultado = await repository
          .listar(busqueda: busqueda, estado: estado)
          .timeout(const Duration(seconds: 25));
      if (carga == _cargaActual) producciones = resultado;
    } catch (e, stackTrace) {
      debugPrint('ProduccionProvider.cargar -> $e\n$stackTrace');
      if (carga == _cargaActual) {
        error = e.toString();
      }
    } finally {
      if (carga == _cargaActual) {
        loading = false;
        hasLoaded = true;
        notifyListeners();
      }
    }
  }

  Future<bool> iniciar(Map<String, dynamic> datos) async {
    error = null;
    try {
      final p = await repository.iniciar(datos);
      producciones.insert(0, p);
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      error = e.toString();
      debugPrint('ProduccionProvider.iniciar -> $e\n$stackTrace');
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
    } catch (e, stackTrace) {
      error = e.toString();
      debugPrint('ProduccionProvider.editar -> $e\n$stackTrace');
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
    } catch (e, stackTrace) {
      error = e.toString();
      debugPrint('ProduccionProvider.registrarDetalles -> $e\n$stackTrace');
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
    } catch (e, stackTrace) {
      error = e.toString();
      debugPrint('ProduccionProvider.finalizar -> $e\n$stackTrace');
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
    } catch (e, stackTrace) {
      error = e.toString();
      debugPrint('ProduccionProvider.anular -> $e\n$stackTrace');
      notifyListeners();
      return false;
    }
  }

  void _reemplazar(int id, ProduccionEntity p) {
    final i = producciones.indexWhere((x) => x.idProduccion == id);
    if (i != -1) producciones[i] = p;
  }
}
