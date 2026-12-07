import 'package:flutter/foundation.dart';
import '../../domain/entities/cliente_entity.dart';
import '../../domain/repositories/cliente_repository.dart';

class ClienteProvider extends ChangeNotifier {
  final ClienteRepository repository;
  ClienteProvider(this.repository);

  List<ClienteEntity> clientes = [];
  bool loading = false;
  String? error;

  void limpiarSesion() {
    clientes = [];
    loading = false;
    error = null;
    notifyListeners();
  }

  Future<void> cargar({String busqueda = '', bool? estado}) async {
    loading = true; error = null; notifyListeners();
    try {
      clientes = await repository.listar(busqueda: busqueda, estado: estado);
    } catch (e) {
      error = e.toString();
      if (kDebugMode) debugPrint('ClienteProvider -> $e');
    } finally { loading = false; notifyListeners(); }
  }

  Future<bool> crear(Map<String, dynamic> datos) async {
    error = null;
    try {
      final c = await repository.crear(datos);
      clientes.insert(0, c);
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> editar(String doc, Map<String, dynamic> datos) async {
    error = null;
    try {
      final c = await repository.editar(doc, datos);
      final i = clientes.indexWhere((x) => x.numeroDocumento == doc);
      if (i != -1) clientes[i] = c;
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> cambiarEstado(String doc, bool estado) async {
    error = null;
    try {
      final c = await repository.cambiarEstado(doc, estado);
      final i = clientes.indexWhere((x) => x.numeroDocumento == doc);
      if (i != -1) clientes[i] = c;
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> eliminar(String doc) async {
    error = null;
    try {
      await repository.eliminar(doc);
      clientes.removeWhere((c) => c.numeroDocumento == doc);
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
