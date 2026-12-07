import 'package:flutter/foundation.dart';
import '../../domain/entities/usuario_entity.dart';
import '../../domain/entities/rol_entity.dart';
import '../../domain/repositories/usuario_repository.dart';

class UsuarioRolProvider extends ChangeNotifier {
  final UsuarioRepository repository;
  UsuarioRolProvider(this.repository);

  List<UsuarioEntity> usuarios = [];
  List<RolEntity> roles = [];
  List<ParPermisoPrivilegio> permisosDisponibles = [];
  bool loading = false;
  String? error;

  void limpiarSesion() {
    usuarios = [];
    roles = [];
    permisosDisponibles = [];
    loading = false;
    error = null;
    notifyListeners();
  }

  Future<void> cargarUsuarios({String busqueda = '', bool? estado}) async {
    loading = true; error = null; notifyListeners();
    try {
      usuarios = await repository.listar(busqueda: busqueda, estado: estado);
    } catch (e) {
      error = e.toString();
      if (kDebugMode) debugPrint('UsuarioRolProvider.cargarUsuarios -> $e');
    } finally { loading = false; notifyListeners(); }
  }

  Future<void> cargarRoles() async {
    loading = true; error = null; notifyListeners();
    try {
      roles = await repository.listarRoles();
    } catch (e) {
      error = e.toString();
    } finally { loading = false; notifyListeners(); }
  }

  Future<void> cargarPermisosDisponibles() async {
    try {
      permisosDisponibles = await repository.permisosDisponibles();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) debugPrint('permisosDisponibles -> $e');
    }
  }

  Future<bool> crearUsuario(Map<String, dynamic> datos) async {
    error = null;
    try {
      final u = await repository.crear(datos);
      usuarios.insert(0, u);
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> editarUsuario(int id, Map<String, dynamic> datos) async {
    error = null;
    try {
      final u = await repository.editar(id, datos);
      final i = usuarios.indexWhere((x) => x.idUsuario == id);
      if (i != -1) usuarios[i] = u;
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> cambiarEstadoUsuario(int id, bool estado) async {
    error = null;
    try {
      final u = await repository.cambiarEstado(id, estado);
      final i = usuarios.indexWhere((x) => x.idUsuario == id);
      if (i != -1) usuarios[i] = u;
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> eliminarUsuario(int id) async {
    error = null;
    try {
      await repository.eliminar(id);
      usuarios.removeWhere((u) => u.idUsuario == id);
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> asignarPermisos(int idRol, List<Map<String, int>> pares) async {
    error = null;
    try {
      final r = await repository.asignarPermisos(idRol, pares);
      final i = roles.indexWhere((x) => x.idRol == idRol);
      if (i != -1) roles[i] = r;
      notifyListeners(); return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }
}
