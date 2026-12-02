import 'package:flutter/foundation.dart';

import '../../core/auth_validators.dart';
import '../../domain/repositories/auth_repository.dart';

class RecuperacionProvider extends ChangeNotifier {
  final AuthRepository repository;

  RecuperacionProvider(this.repository);

  bool _loading = false;
  bool get loading => _loading;

  String? _error;
  String? get error => _error;

  String? _mensaje;
  String? get mensaje => _mensaje;

  String? _codigoDesarrollo;
  String? get codigoDesarrollo => _codigoDesarrollo;

  void limpiar() {
    _error = null;
    _mensaje = null;
    _codigoDesarrollo = null;
    notifyListeners();
  }

  Future<bool> solicitarCodigo(String correo) async {
    final errCorreo = AuthValidators.validarCorreo(correo);
    if (errCorreo != null) {
      _error = errCorreo;
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    _mensaje = null;
    _codigoDesarrollo = null;
    notifyListeners();

    try {
      final res = await repository.recuperarClave(correo.toLowerCase().trim());
      _mensaje = (res['mensaje'] ??
              'Si el correo está registrado, te enviamos un código de 6 dígitos')
          .toString();
      if (kDebugMode && res['codigo_desarrollo'] != null) {
        _codigoDesarrollo = res['codigo_desarrollo'].toString();
      }
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> validarToken(String correo, String codigo) async {
    final errCodigo = AuthValidators.validarCodigo(codigo);
    if (errCodigo != null) {
      _error = errCodigo;
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    _mensaje = null;
    notifyListeners();

    try {
      final res = await repository.validarToken(
        correo.toLowerCase().trim(),
        codigo.trim(),
      );
      _mensaje = (res['mensaje'] ?? 'Código válido.').toString();
      _loading = false;
      notifyListeners();
      return res['valido'] == true;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> cambiarClave({
    required String correo,
    required String codigo,
    required String nuevaContrasenia,
    required String confirmarContrasenia,
  }) async {
    final errClave = AuthValidators.validarContrasenia(nuevaContrasenia);
    if (errClave != null) {
      _error = errClave;
      notifyListeners();
      return false;
    }
    final errConf = AuthValidators.validarConfirmacion(
      nuevaContrasenia,
      confirmarContrasenia,
    );
    if (errConf != null) {
      _error = errConf;
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    _mensaje = null;
    notifyListeners();

    try {
      _mensaje = await repository.cambiarClave(
        correo: correo.toLowerCase().trim(),
        codigo: codigo.trim(),
        nuevaContrasenia: nuevaContrasenia,
        confirmarContrasenia: confirmarContrasenia,
      );
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }
}
