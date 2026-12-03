// Tests de la Fase 6 — Fresas del Oriente
//
// Repositorios falsos inyectados para no tocar la red ni el backend.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:api_rest/core/api_client.dart';
import 'package:api_rest/core/auth_validators.dart';
import 'package:api_rest/domain/entities/auth_entity.dart';
import 'package:api_rest/domain/entities/cliente_entity.dart';
import 'package:api_rest/domain/entities/dashboard_entity.dart';
import 'package:api_rest/domain/entities/producto_entity.dart';
import 'package:api_rest/domain/entities/venta_entity.dart';
import 'package:api_rest/domain/repositories/auth_repository.dart';
import 'package:api_rest/domain/repositories/cliente_repository.dart';
import 'package:api_rest/domain/repositories/dashboard_repository.dart';
import 'package:api_rest/domain/repositories/producto_repository.dart';
import 'package:api_rest/domain/repositories/venta_repository.dart';
import 'package:api_rest/presentation/providers/auth_provider.dart';
import 'package:api_rest/presentation/providers/recuperacion_provider.dart';
import 'package:api_rest/presentation/providers/cliente_provider.dart';
import 'package:api_rest/presentation/providers/dashboard_provider.dart';
import 'package:api_rest/presentation/providers/producto_provider.dart';
import 'package:api_rest/presentation/providers/theme_provider.dart';
import 'package:api_rest/presentation/providers/venta_provider.dart';
import 'package:api_rest/presentation/screens/home_screen.dart';
import 'package:api_rest/presentation/screens/login_screen.dart';

// ── Repositorios falsos ────────────────────────────────────────────────────

class FakeAuthRepo implements AuthRepository {
  @override
  Future<AuthEntity> login(String correo, String contrasenia) async {
    if (correo == 'admin@gmail.com' && contrasenia == 'fresas123') {
      return const AuthEntity(
        token: 'fake-token',
        idUsuario: 1,
        nombre: 'Admin',
        apellido: 'Fresas',
        correo: 'admin@gmail.com',
        rol: 'Administrador',
        permisos: [
          PermisoEntity(permiso: 'Ventas', privilegio: 'Registrar'),
          PermisoEntity(permiso: 'Dashboard', privilegio: 'Consultar'),
          PermisoEntity(permiso: 'Producción', privilegio: 'Consultar'),
          PermisoEntity(permiso: 'Clientes', privilegio: 'Consultar'),
          PermisoEntity(permiso: 'Productos', privilegio: 'Consultar'),
        ],
      );
    }
    throw const ApiException('Credenciales incorrectas.', 401);
  }

  @override
  Future<AuthEntity> me() async => const AuthEntity(
    token: 'fake-token',
    idUsuario: 1,
    nombre: 'Admin',
    apellido: 'Fresas',
    correo: 'admin@gmail.com',
    rol: 'Administrador',
    permisos: [],
  );

  @override
  Future<AuthEntity> getPerfil() async => me();

  @override
  Future<AuthEntity> actualizarPerfil(Map<String, dynamic> datos) async => me();

  @override
  Future<Map<String, dynamic>> recuperarClave(String correo) async => {
    'mensaje':
        'Si el correo está registrado, te enviamos un código de 6 dígitos',
    'codigo_desarrollo': '123456',
  };

  @override
  Future<Map<String, dynamic>> validarToken(
    String correo,
    String codigo,
  ) async {
    if (codigo == '123456') {
      return {'valido': true, 'mensaje': 'Código válido.'};
    }
    throw const ApiException(
      'Código incorrecto o expirado. Solicita uno nuevo.',
      400,
    );
  }

  @override
  Future<String> cambiarClave({
    required String correo,
    required String codigo,
    required String nuevaContrasenia,
    required String confirmarContrasenia,
  }) async {
    if (codigo != '123456') {
      throw const ApiException(
        'Código incorrecto o expirado. Solicita uno nuevo.',
        400,
      );
    }
    return 'Contraseña actualizada correctamente. Inicia sesión.';
  }
}

class FakeProductoRepo implements ProductoRepository {
  static const _productos = <ProductoEntity>[
    ProductoEntity(
      idProducto: 1,
      nombreCategoria: 'Calibre 1',
      tipoProducto: 'Congelada',
      presentacion: 'Bolsa 1 kg',
      unidadMedida: 'bolsa',
      precioCompra: 10000,
      precioVentaDetal: 15000,
      precioVentaMayorista: 13000,
      stockMinimo: 5,
      estado: true,
    ),
    ProductoEntity(
      idProducto: 2,
      nombreCategoria: 'Calibre 1',
      tipoProducto: 'Fresca',
      presentacion: 'Granel',
      unidadMedida: 'kg',
      precioCompra: 8000,
      precioVentaDetal: 12000,
      precioVentaMayorista: 10500,
      stockMinimo: 5,
      estado: true,
    ),
  ];

  static const _stock = <StockProductoEntity>[
    StockProductoEntity(
      idProducto: 1,
      nombreCategoria: 'Calibre 1',
      tipoProducto: 'Congelada',
      presentacion: 'Bolsa 1 kg',
      unidadMedida: 'bolsa',
      stockVendible: 2,
      stockVencido: 0,
      stockMinimo: 5,
      stockBajo: true,
    ),
    StockProductoEntity(
      idProducto: 2,
      nombreCategoria: 'Calibre 1',
      tipoProducto: 'Fresca',
      presentacion: 'Granel',
      unidadMedida: 'kg',
      stockVendible: 10,
      stockVencido: 0,
      stockMinimo: 5,
      stockBajo: false,
    ),
  ];

  @override
  Future<List<ProductoEntity>> listar({
    String busqueda = '',
    bool? estado,
    String? tipoProducto,
  }) async => _productos;

  @override
  Future<List<StockProductoEntity>> stock() async => _stock;

  @override
  Future<ProductoEntity> detalle(int id) async => _productos.first;

  @override
  Future<ProductoEntity> crear(Map<String, dynamic> datos) async =>
      _productos.first;

  @override
  Future<ProductoEntity> editar(int id, Map<String, dynamic> datos) async =>
      _productos.first;

  @override
  Future<ProductoEntity> cambiarEstado(int id, bool estado) async =>
      _productos.first;

  @override
  Future<void> eliminar(int id) async {}
}

class FakeClienteRepo implements ClienteRepository {
  @override
  Future<List<ClienteEntity>> listar({
    String busqueda = '',
    bool? estado,
  }) async => const [
    ClienteEntity(
      numeroDocumento: '222222222222',
      tipoDocumento: 'CC',
      nombreCliente: 'Cliente General',
      estado: true,
    ),
  ];

  @override
  Future<ClienteEntity> detalle(String doc) async => (await listar()).first;

  @override
  Future<ClienteEntity> crear(Map<String, dynamic> datos) async =>
      (await listar()).first;

  @override
  Future<ClienteEntity> editar(String doc, Map<String, dynamic> datos) async =>
      (await listar()).first;

  @override
  Future<ClienteEntity> cambiarEstado(String doc, bool estado) async =>
      (await listar()).first;

  @override
  Future<void> eliminar(String doc) async {}
}

class FakeDashboardRepo implements DashboardRepository {
  @override
  Future<DashboardResumenEntity> resumen() async =>
      const DashboardResumenEntity(
        ventasDia: ResumenVentasEntity(cantidad: 3, importe: 90000),
        ventasMes: ResumenVentasEntity(cantidad: 12, importe: 360000),
        ingresosMes: 360000,
        costosMes: 200000,
        utilidadMes: 160000,
        top5Productos: [],
        alertasStockBajo: [],
        alertasVencimiento: [],
      );

  @override
  Future<Map<String, dynamic>> ventasPorRango(
    String desde,
    String hasta,
  ) async => {};
}

class FakeVentaRepo implements VentaRepository {
  bool simularStockInsuficiente = false;
  int llamadasCrear = 0;

  @override
  Future<List<VentaEntity>> listar({
    String busqueda = '',
    bool? estado,
  }) async => [];

  @override
  Future<VentaEntity> detalle(int id) async => _ventaFake(15000);

  @override
  Future<VentaEntity> crear({
    required String numeroDocumento,
    required String tipoVenta,
    required List<ItemVentaEntity> items,
    required List<PagoVentaEntity> pagos,
    double iva = 0,
    double descuentoTotal = 0,
    DateTime? fechaVenta,
  }) async {
    llamadasCrear++;
    if (simularStockInsuficiente) {
      throw const ApiException('Stock insuficiente para Calibre 1.', 409);
    }
    final total = pagos.fold<double>(0, (acc, p) => acc + p.montoRecibido);
    return _ventaFake(total);
  }

  @override
  Future<VentaEntity> actualizar(int id, Map<String, dynamic> datos) async =>
      _ventaFake(15000);

  @override
  Future<VentaEntity> anular(int id, String motivo) async => _ventaFake(15000);

  @override
  Future<void> eliminar(int id) async {}

  @override
  Future<List<LoteDisponibleEntity>> listarLotes(int idProducto) async => [
    LoteDisponibleEntity(
      idLote: 1,
      numeroLote: 'LOTE-001',
      cantidadDisponible: 10,
      fechaVencimiento: DateTime(2027, 6, 1),
      nombreUbicacion: 'Módulo 315',
    ),
  ];

  VentaEntity _ventaFake(double total) => VentaEntity(
    idVenta: 1,
    numeroDocumento: '222222222222',
    nombreCliente: 'Cliente General',
    tipoVenta: 'Detal',
    fechaVenta: DateTime(2026, 11, 25),
    iva: 0,
    descuentoTotal: 0,
    totalPagar: total,
    estado: true,
    usuario: 'Admin Fresas',
  );
}

// ── Helpers ────────────────────────────────────────────────────────────────

Widget _wrap({
  required Widget child,
  required List<ChangeNotifierProvider> providers,
}) => MultiProvider(
  providers: providers,
  child: MaterialApp(home: child),
);

List<ChangeNotifierProvider> _allProviders({
  AuthProvider? authProvider,
  VentaProvider? ventaProvider,
}) => [
  ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
  ChangeNotifierProvider<AuthProvider>(
    create: (_) => authProvider ?? AuthProvider(FakeAuthRepo()),
  ),
  ChangeNotifierProvider<ProductoProvider>(
    create: (_) => ProductoProvider(FakeProductoRepo()),
  ),
  ChangeNotifierProvider<ClienteProvider>(
    create: (_) => ClienteProvider(FakeClienteRepo()),
  ),
  ChangeNotifierProvider<VentaProvider>(
    create: (_) => ventaProvider ?? VentaProvider(FakeVentaRepo()),
  ),
  ChangeNotifierProvider<DashboardProvider>(
    create: (_) => DashboardProvider(FakeDashboardRepo()),
  ),
];

// ── Tests de Login ─────────────────────────────────────────────────────────

void main() {
  testWidgets('LoginScreen muestra campos correo y contraseña', (tester) async {
    await tester.pumpWidget(
      _wrap(
        child: const LoginScreen(),
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(FakeAuthRepo()),
          ),
        ],
      ),
    );
    expect(find.text('Fresas del Oriente'), findsOneWidget);
    expect(find.text('Correo'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('Ingresar'), findsOneWidget);
  });

  testWidgets('LoginScreen muestra errores de validación con campos vacíos', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        child: const LoginScreen(),
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(FakeAuthRepo()),
          ),
        ],
      ),
    );
    await tester.tap(find.text('Ingresar'));
    await tester.pump();
    expect(find.text('Ingrese un correo válido'), findsOneWidget);
    expect(find.text('Ingrese la contraseña'), findsOneWidget);
  });

  test('AuthProvider.login autentica y expone permisos RBAC', () async {
    final provider = AuthProvider(FakeAuthRepo());
    final ok = await provider.login('admin@gmail.com', 'fresas123');
    expect(ok, isTrue);
    expect(provider.isAuthenticated, isTrue);
    expect(provider.auth?.rol, 'Administrador');
    expect(provider.puede('Ventas', 'Registrar'), isTrue);
    expect(provider.puede('Clientes', 'Consultar'), isTrue);
    expect(provider.puede('Compras', 'Registrar'), isFalse);
  });

  test(
    'AuthProvider.login expone error con credenciales incorrectas',
    () async {
      final provider = AuthProvider(FakeAuthRepo());
      final ok = await provider.login('otro@mail.com', 'mala');
      expect(ok, isFalse);
      expect(provider.error, 'Credenciales incorrectas.');
      expect(provider.isAuthenticated, isFalse);
    },
  );

  testWidgets(
    'LoginScreen con credenciales válidas navega a HomeScreen con Dashboard primero',
    (tester) async {
      await tester.pumpWidget(
        _wrap(child: const LoginScreen(), providers: _allProviders()),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Correo'),
        'admin@gmail.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contraseña'),
        'fresas123',
      );
      await tester.tap(find.text('Ingresar'));
      await tester.pumpAndSettle();

      // HomeScreen visible
      expect(find.byType(HomeScreen), findsOneWidget);
      // El AppBar muestra "Dashboard" (primer módulo)
      expect(find.text('Dashboard'), findsWidgets);
      // Ventas también accesible
      expect(find.text('Ventas'), findsWidgets);
      // Compras no está en los permisos del FakeAuthRepo
      expect(find.text('Compras'), findsNothing);
    },
  );

  // ── Tests de lógica de ventas (sin montar la pantalla compleja) ───────────

  test('VentaEntity incluye iva y descuentoTotal con valores por defecto', () {
    final v = VentaEntity(
      idVenta: 1,
      numeroDocumento: '111',
      nombreCliente: 'Test',
      tipoVenta: 'Detal',
      fechaVenta: DateTime(2026, 1, 1),
      totalPagar: 15000,
      estado: true,
      usuario: 'Admin',
    );
    expect(v.iva, 0.0);
    expect(v.descuentoTotal, 0.0);
  });

  test('VentaEntity con iva y descuento explícitos', () {
    final v = VentaEntity(
      idVenta: 2,
      numeroDocumento: '222',
      nombreCliente: 'Cliente',
      tipoVenta: 'Mayorista',
      fechaVenta: DateTime(2026, 11, 25),
      iva: 1900,
      descuentoTotal: 500,
      totalPagar: 11400,
      estado: true,
      usuario: 'Admin',
    );
    expect(v.iva, 1900.0);
    expect(v.descuentoTotal, 500.0);
    expect(v.totalPagar, 11400.0);
  });

  test(
    'VentaProvider.calcularTotal calcula correctamente Detal y Mayorista',
    () async {
      final prov = VentaProvider(FakeVentaRepo());
      final productos = await FakeProductoRepo().listar();
      final carrito = <int, double>{1: 2, 2: 3};

      // id=1: Detal=15000 × 2 = 30000; id=2: Detal=12000 × 3 = 36000 → 66000
      expect(prov.calcularTotal(carrito, productos, 'Detal'), 66000);
      // id=1: Mayor=13000 × 2 = 26000; id=2: Mayor=10500 × 3 = 31500 → 57500
      expect(prov.calcularTotal(carrito, productos, 'Mayorista'), 57500);
    },
  );

  test('VentaProvider.validarStockCarrito detecta exceso de stock', () async {
    final prov = VentaProvider(FakeVentaRepo());
    final stock = await FakeProductoRepo().stock();

    // 2 bolsas disponibles de prod 1 → pedir 2 es válido
    expect(prov.validarStockCarrito({1: 2}, stock), isNull);
    // Pedir 3 supera stockVendible=2
    final err = prov.validarStockCarrito({1: 3}, stock);
    expect(err, isNotNull);
    expect(err, contains('Stock insuficiente'));
  });

  test('VentaProvider.crear registra la venta correctamente', () async {
    final repo = FakeVentaRepo();
    final prov = VentaProvider(repo);

    final ok = await prov.crear(
      numeroDocumento: '222222222222',
      tipoVenta: 'Detal',
      items: const [ItemVentaEntity(idProducto: 1, cantidad: 2)],
      pagos: const [PagoVentaEntity(metodo: 'Efectivo', montoRecibido: 30000)],
    );
    expect(ok, isTrue);
    expect(prov.ventaActual?.totalPagar, 30000);
    expect(prov.ventas.length, 1);
    expect(repo.llamadasCrear, 1);
  });

  test('VentaProvider.crear expone error 409 sin stock', () async {
    final repo = FakeVentaRepo()..simularStockInsuficiente = true;
    final prov = VentaProvider(repo);

    final fail = await prov.crear(
      numeroDocumento: '222222222222',
      tipoVenta: 'Detal',
      items: const [ItemVentaEntity(idProducto: 1, cantidad: 50)],
      pagos: const [PagoVentaEntity(metodo: 'Efectivo', montoRecibido: 30000)],
    );
    expect(fail, isFalse);
    expect(prov.error, contains('Stock insuficiente'));
  });

  // ── Tests de Clientes y Productos ─────────────────────────────────────────

  test('ClienteProvider ejecuta crear, editar y cambiarEstado', () async {
    final prov = ClienteProvider(FakeClienteRepo());

    expect(
      await prov.crear({
        'numero_documento': '123456789',
        'tipo_documento': 'CC',
        'nombre_cliente': 'Cliente Prueba',
      }),
      true,
    );
    expect(prov.clientes.isNotEmpty, true);

    expect(await prov.editar('123456789', {'nombre_cliente': 'Editado'}), true);
    expect(await prov.cambiarEstado('123456789', false), true);
  });

  test('ProductoProvider ejecuta crear, editar y cambiarEstado', () async {
    final prov = ProductoProvider(FakeProductoRepo());

    expect(
      await prov.crear({
        'id_categoria': 1,
        'tipo_producto': 'Fresca',
        'presentacion': 'Caja 2 kg',
        'unidad_medida': 'kg',
        'precio_compra': 10000,
        'precio_venta_detal': 15000,
        'precio_venta_mayorista': 13000,
        'stock_minimo': 5,
      }),
      true,
    );
    expect(prov.productos.isNotEmpty, true);

    expect(await prov.editar(1, {'presentacion': 'Caja 3 kg'}), true);
    expect(await prov.cambiarEstado(1, false), true);
  });

  // ── Tests de recuperación de contraseña ───────────────────────────────────

  test(
    'AuthValidators.validarCodigo exige exactamente 6 dígitos numéricos',
    () {
      expect(AuthValidators.validarCodigo('123456'), isNull);
      expect(AuthValidators.validarCodigo('12345'), isNotNull);
      expect(AuthValidators.validarCodigo('12a456'), isNotNull);
      expect(AuthValidators.validarCodigo(''), isNotNull);
    },
  );

  test('AuthValidators validarContrasenia y validarConfirmacion', () {
    expect(AuthValidators.validarContrasenia('fresas123'), isNull);
    expect(AuthValidators.validarContrasenia('123'), isNotNull);
    expect(AuthValidators.validarContrasenia('sololetras'), isNotNull);
    expect(AuthValidators.validarContrasenia('12345678'), isNotNull);
    expect(
      AuthValidators.validarConfirmacion('fresas123', 'fresas123'),
      isNull,
    );
    expect(
      AuthValidators.validarConfirmacion('fresas123', 'otra1234'),
      isNotNull,
    );
  });

  test('RecuperacionProvider completa flujo exitoso', () async {
    final prov = RecuperacionProvider(FakeAuthRepo());

    expect(await prov.solicitarCodigo('admin@gmail.com'), isTrue);
    expect(prov.mensaje, contains('6 dígitos'));
    expect(prov.codigoDesarrollo, '123456');

    expect(await prov.validarToken('admin@gmail.com', '123456'), isTrue);
    expect(prov.error, isNull);

    expect(
      await prov.cambiarClave(
        correo: 'admin@gmail.com',
        codigo: '123456',
        nuevaContrasenia: 'fresas123',
        confirmarContrasenia: 'fresas123',
      ),
      isTrue,
    );
    expect(prov.mensaje, contains('Contraseña actualizada'));
  });

  test(
    'RecuperacionProvider maneja código erróneo y contraseñas distintas',
    () async {
      final prov = RecuperacionProvider(FakeAuthRepo());

      expect(await prov.validarToken('admin@gmail.com', '000000'), isFalse);
      expect(prov.error, contains('Código incorrecto o expirado'));

      expect(
        await prov.cambiarClave(
          correo: 'admin@gmail.com',
          codigo: '123456',
          nuevaContrasenia: 'fresas123',
          confirmarContrasenia: 'otraClave1',
        ),
        isFalse,
      );
      expect(prov.error, 'Las contraseñas no coinciden');
    },
  );
}
