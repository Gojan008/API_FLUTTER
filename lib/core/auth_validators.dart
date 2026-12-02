/// Validadores compartidos para el flujo de autenticación y recuperación.
class AuthValidators {
  static final RegExp _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _letraRe = RegExp(r'[A-Za-z]');
  static final RegExp _numeroRe = RegExp(r'\d');
  static final RegExp _codigoRe = RegExp(r'^\d{6}$');

  static String? validarCorreo(String? valor) {
    final limpio = (valor ?? '').trim();
    if (limpio.isEmpty || !_emailRe.hasMatch(limpio)) {
      return 'Ingresa un correo válido';
    }
    return null;
  }

  static String? validarCodigo(String? valor) {
    final limpio = (valor ?? '').trim();
    if (!_codigoRe.hasMatch(limpio)) {
      return 'Ingresa los 6 dígitos del código';
    }
    return null;
  }

  /// Regla oficial: mínimo 8 caracteres, al menos 1 letra y 1 número.
  static String? validarContrasenia(String? valor) {
    final clave = valor ?? '';
    if (clave.length < 8 ||
        !_letraRe.hasMatch(clave) ||
        !_numeroRe.hasMatch(clave)) {
      return 'Mínimo 8 caracteres, al menos 1 letra y 1 número';
    }
    return null;
  }

  static String? validarConfirmacion(String? nueva, String? confirmar) {
    if ((confirmar ?? '').isEmpty) {
      return 'Confirma la contraseña';
    }
    if (nueva != confirmar) {
      return 'Las contraseñas no coinciden';
    }
    return null;
  }
}
