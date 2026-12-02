// Tests de la Fase 6 — Fresas del Oriente
//
// Repositorios falsos inyectados para no tocar la red.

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
import 'package:api_rest/presentation/screens/ventas_pos_screen.dart';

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
  Future<Map<String, dynamic>> recuperarClave(String correo) async => {
    'mensaje': 'Si el correo está registrado, te enviamos un código de 6 dígitos',
    'codigo_desarrollo': '123456',
  };

  @override
  Future<Map<String, dynamic>> validarToken(String correo, String codigo) async {
    if (codigo == '123456') {
      return {
        'valido': true,
        'mensaje': 'Código válido. Define tu nueva contraseña.',
      };
    }
    throw const ApiException('Código incorrecto o expirado. Solicita uno nuevo.', 400);
  }

  @override
  Future<String> cambiarClave({
    required String correo,
    required String codigo,
    required String nuevaContrasenia,
    required String confirmarContrasenia,
  }) async {
    if (codigo != '123456') {
      throw const ApiException('Código incorrecto o expirado. Solicita uno nuevo.', 400);
    }
    return 'Contraseña actualizada correctamente. Inicia sesión.';
  }
}

class FakeProductoRepo implements ProductoRepository {
  final List<ProductoEntity> _productos = const [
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

  final List<StockProductoEntity> _stock = const [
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
  Future<ClienteEntity> detalle(String numeroDocumento) async =>
      (await listar()).first;

  @override
  Future<ClienteEntity> crear(Map<String, dynamic> datos) async =>
      (await listar()).first;

  @override
  Future<ClienteEntity> editar(
    String numeroDocumento,
    Map<String, dynamic> datos,
  ) async => (await listar()).first;

  @override
  Future<ClienteEntity> cambiarEstado(
    String numeroDocumento,
    bool estado,
  ) async => (await listar()).first;
}

class FakeDashboardRepo implements DashboardRepository {
  @override
  Future<DashboardResumenEntity> resumen() async => const DashboardResumenEntity(
    ventasDia: ResumenVentasEntity(cantidad: 0, importe: 0),
    ventasMes: ResumenVentasEntity(cantidad: 0, importe: 0),
    ingresosMes: 0,
    costosMes: 0,
    utilidadMes: 0,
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
  }) async {
    llamadasCrear++;
    if (simularStockInsuficiente) {
      throw const ApiException('Stock insuficiente para Calibre 1.', 409);
    }
    final total = pagos.fold<double>(0, (acc, p) => acc + p.montoRecibido);
    return _ventaFake(total);
  }

  @override
  Future<VentaEntity> anular(int id, String motivo) async => _ventaFake(15000);

  VentaEntity _ventaFake(double total) => VentaEntity(
    idVenta: 1,
    numeroDocumento: '222222222222',
    nombreCliente: 'Cliente General',
    tipoVenta: 'Detal',
    fechaVenta: DateTime(2026, 11, 25),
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

List<ChangeNotifierProvider> _posProviders({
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

void main() {
  // ── Tests de Login ──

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

  testWidgets('LoginScreen muestra error de validación con campos vacíos', (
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
    expect(provider.puede('Clientes', 'Consultar'), isFalse);
  });

  test('AuthProvider.login expone error con credenciales incorrectas', () async {
    final provider = AuthProvider(FakeAuthRepo());
    final ok = await provider.login('otro@mail.com', 'mala');
    expect(ok, isFalse);
    expect(provider.error, 'Credenciales incorrectas.');
    expect(provider.isAuthenticated, isFalse);
  });

  testWidgets('LoginScreen navega a HomeScreen y construye menú RBAC real', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(child: const LoginScreen(), providers: _posProviders()),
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

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Ventas / POS'), findsWidgets);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Clientes'), findsNothing);
  });

  // ── Tests de Ventas (lógica de negocio + UI POS) ──

  test('VentaProvider.calcularTotal calcula totales en Detal y Mayorista', () async {
    final ventaProv = VentaProvider(FakeVentaRepo());
    final productos = await FakeProductoRepo().listar();
    final carrito = <int, double>{1: 2, 2: 3};

    expect(ventaProv.calcularTotal(carrito, productos, 'Detal'), 66000);
    expect(ventaProv.calcularTotal(carrito, productos, 'Mayorista'), 57500);
  });

  test('VentaProvider.validarStockCarrito detecta stock insuficiente', () async {
    final ventaProv = VentaProvider(FakeVentaRepo());
    final stock = await FakeProductoRepo().stock();

    expect(ventaProv.validarStockCarrito({1: 2}, stock), isNull);
    final error = ventaProv.validarStockCarrito({1: 3}, stock);
    expect(error, isNotNull);
    expect(error, contains('Stock insuficiente'));
  });

  test('VentaProvider.crear registra la venta y maneja error 409', () async {
    final repo = FakeVentaRepo();
    final provider = VentaProvider(repo);

    final ok = await provider.crear(
      numeroDocumento: '222222222222',
      tipoVenta: 'Detal',
      items: const [ItemVentaEntity(idProducto: 1, cantidad: 2)],
      pagos: const [PagoVentaEntity(metodo: 'Efectivo', montoRecibido: 30000)],
    );
    expect(ok, isTrue);
    expect(provider.ventaActual?.totalPagar, 30000);
    expect(provider.ventas.length, 1);

    repo.simularStockInsuficiente = true;
    final fail = await provider.crear(
      numeroDocumento: '222222222222',
      tipoVenta: 'Detal',
      items: const [ItemVentaEntity(idProducto: 1, cantidad: 50)],
      pagos: const [PagoVentaEntity(metodo: 'Efectivo', montoRecibido: 30000)],
    );
    expect(fail, isFalse);
    expect(provider.error, contains('Stock insuficiente'));
  });

  testWidgets(
    'VentasPosScreen calcula total y valida stock insuficiente en el carrito',
    (tester) async {
      final ventaRepo = FakeVentaRepo();
      final ventaProv = VentaProvider(ventaRepo);

      await tester.pumpWidget(
        _wrap(
          child: const Scaffold(body: VentasPosScreen()),
          providers: _posProviders(ventaProvider: ventaProv),
        ),
      );
      await tester.pumpAndSettle();

      // Producto 1 tiene stockVendible = 2 y precio Detal = 15000
      final addBtns = find.widgetWithIcon(FilledButton, Icons.add);
      expect(addBtns, findsNWidgets(2));

      // Agregar 1ra y 2da unidad de Producto 1 (total = 30000)
      await tester.tap(addBtns.first);
      await tester.pump();
      await tester.tap(addBtns.first);
      await tester.pump();

      expect(find.text('Total estimado'), findsOneWidget);
      expect(find.text('\$30000'), findsOneWidget);

      // Intentar agregar 3ra unidad excediendo stockVendible (2)
      await tester.tap(addBtns.first);
      await tester.pump();
      expect(find.textContaining('Stock insuficiente'), findsOneWidget);
      expect(find.text('\$30000'), findsOneWidget);

      // Registrar venta válida
      await tester.enterText(
        find.widgetWithText(TextField, 'Documento cliente'),
        '222222222222',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Monto recibido'),
        '30000',
      );
      await tester.tap(find.text('Registrar venta'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(ventaRepo.llamadasCrear, 1);
      expect(find.textContaining('Venta registrada'), findsOneWidget);
    },
  );

  test('ClienteProvider ejecuta crear, editar y cambiarEstado', () async {
    final repo = FakeClienteRepo();
    final prov = ClienteProvider(repo);

    final okCrear = await prov.crear({
      'numero_documento': '123456789',
      'tipo_documento': 'CC',
      'nombre_cliente': 'Cliente Prueba',
    });
    expect(okCrear, true);
    expect(prov.clientes.isNotEmpty, true);

    final okEditar = await prov.editar('123456789', {
      'nombre_cliente': 'Cliente Editado',
    });
    expect(okEditar, true);

    final okEstado = await prov.cambiarEstado('123456789', false);
    expect(okEstado, true);
  });

  test('ProductoProvider ejecuta crear, editar y cambiarEstado', () async {
    final repo = FakeProductoRepo();
    final prov = ProductoProvider(repo);

    final okCrear = await prov.crear({
      'id_categoria': 1,
      'tipo_producto': 'Fresca',
      'presentacion': 'Caja 2 kg',
      'unidad_medida': 'kg',
      'precio_compra': 10000,
      'precio_venta_detal': 15000,
      'precio_venta_mayorista': 13000,
      'stock_minimo': 5,
    });
    expect(okCrear, true);
    expect(prov.productos.isNotEmpty, true);

    final okEditar = await prov.editar(1, {
      'presentacion': 'Caja 3 kg',
    });
    expect(okEditar, true);

    final okEstado = await prov.cambiarEstado(1, false);
    expect(okEstado, true);
  });

  // ── Tests de Bloque AUTH (Recuperación de contraseña) ──

  test('AuthValidators.validarCodigo exige exactamente 6 dígitos numéricos', () {
    expect(AuthValidators.validarCodigo('123456'), isNull);
    expect(AuthValidators.validarCodigo('12345'), isNotNull);
    expect(AuthValidators.validarCodigo('12a456'), isNotNull);
    expect(AuthValidators.validarCodigo(''), isNotNull);
  });

  test('AuthValidators.validarContrasenia y validarConfirmacion aplican regla', () {
    expect(AuthValidators.validarContrasenia('fresas123'), isNull);
    expect(AuthValidators.validarContrasenia('123'), isNotNull);
    expect(AuthValidators.validarContrasenia('sololetras'), isNotNull);
    expect(AuthValidators.validarContrasenia('12345678'), isNotNull);
    expect(AuthValidators.validarConfirmacion('fresas123', 'fresas123'), isNull);
    expect(AuthValidators.validarConfirmacion('fresas123', 'otra1234'), isNotNull);
  });

  test('RecuperacionProvider completa flujo exitoso con FakeAuthRepo', () async {
    final prov = RecuperacionProvider(FakeAuthRepo());

    final okSol = await prov.solicitarCodigo('admin@gmail.com');
    expect(okSol, isTrue);
    expect(prov.mensaje, contains('6 dígitos'));
    expect(prov.codigoDesarrollo, '123456');

    final okVal = await prov.validarToken('admin@gmail.com', '123456');
    expect(okVal, isTrue);
    expect(prov.error, isNull);

    final okCam = await prov.cambiarClave(
      correo: 'admin@gmail.com',
      codigo: '123456',
      nuevaContrasenia: 'fresas123',
      confirmarContrasenia: 'fresas123',
    );
    expect(okCam, isTrue);
    expect(prov.mensaje, contains('Contraseña actualizada'));
  });

  test('RecuperacionProvider maneja código erróneo, expirado y claves distintas', () async {
    final prov = RecuperacionProvider(FakeAuthRepo());

    // Código erróneo
    final err1 = await prov.validarToken('admin@gmail.com', '000000');
    expect(err1, isFalse);
    expect(prov.error, contains('Código incorrecto o expirado'));

    // Código expirado (simulado al cambiar clave con token inválido/expirado)
    final errExp = await prov.cambiarClave(
      correo: 'admin@gmail.com',
      codigo: '999999',
      nuevaContrasenia: 'fresas123',
      confirmarContrasenia: 'fresas123',
    );
    expect(errExp, isFalse);
    expect(prov.error, contains('Código incorrecto o expirado'));

    // Contraseñas distintas
    final errDist = await prov.cambiarClave(
      correo: 'admin@gmail.com',
      codigo: '123456',
      nuevaContrasenia: 'fresas123',
      confirmarContrasenia: 'otraClave1',
    );
    expect(errDist, isFalse);
    expect(prov.error, 'Las contraseñas no coinciden');
  });
}
