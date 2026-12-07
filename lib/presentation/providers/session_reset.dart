import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'auth_provider.dart';
import 'cliente_provider.dart';
import 'dashboard_provider.dart';
import 'producto_provider.dart';
import 'produccion_provider.dart';
import 'recuperacion_provider.dart';
import 'usuario_provider.dart';
import 'venta_provider.dart';

T? _readOptional<T>(BuildContext context) {
  try {
    return context.read<T>();
  } on ProviderNotFoundException {
    return null;
  }
}

VoidCallback prepararLimpiezaDeSesion(BuildContext context) {
  final producto = _readOptional<ProductoProvider>(context);
  final produccion = _readOptional<ProduccionProvider>(context);
  final dashboard = _readOptional<DashboardProvider>(context);
  final venta = _readOptional<VentaProvider>(context);
  final cliente = _readOptional<ClienteProvider>(context);
  final usuario = _readOptional<UsuarioRolProvider>(context);
  final recuperacion = _readOptional<RecuperacionProvider>(context);

  return () {
    producto?.limpiarSesion();
    produccion?.limpiarSesion();
    dashboard?.limpiarSesion();
    venta?.limpiarSesion();
    cliente?.limpiarSesion();
    usuario?.limpiarSesion();
    recuperacion?.limpiar();
  };
}

void limpiarProvidersDeSesion(BuildContext context) =>
    prepararLimpiezaDeSesion(context)();

Future<void> cerrarSesionYLimpiar(
  BuildContext context,
  AuthProvider auth,
) async {
  final limpiar = prepararLimpiezaDeSesion(context);
  await auth.logout();
  limpiar();
}
