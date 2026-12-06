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
import 'package:api_rest/domain/entities/produccion_entity.dart';
import 'package:api_rest/domain/entities/venta_entity.dart';
import 'package:api_rest/domain/repositories/auth_repository.dart';
import 'package:api_rest/domain/repositories/cliente_repository.dart';
import 'package:api_rest/domain/repositories/dashboard_repository.dart';
import 'package:api_rest/domain/repositories/producto_repository.dart';
import 'package:api_rest/domain/repositories/produccion_repository.dart';
import 'package:api_rest/domain/repositories/venta_repository.dart';
import 'package:api_rest/main.dart';
import 'package:api_rest/presentation/providers/auth_provider.dart';
import 'package:api_rest/presentation/providers/recuperacion_provider.dart';
import 'package:api_rest/presentation/providers/cliente_provider.dart';
import 'package:api_rest/presentation/providers/dashboard_provider.dart';
import 'package:api_rest/presentation/providers/producto_provider.dart';
import 'package:api_rest/presentation/providers/produccion_provider.dart';
import 'package:api_rest/presentation/providers/theme_provider.dart';
import 'package:api_rest/presentation/providers/venta_provider.dart';
import 'package:api_rest/presentation/authentication/widgets/login_form.dart';
import 'package:api_rest/presentation/screens/dashboard_screen.dart';
import 'package:api_rest/presentation/screens/home_screen.dart';
import 'package:api_rest/presentation/screens/login_screen.dart';
import 'package:api_rest/presentation/screens/produccion_screen.dart';
import 'package:api_rest/presentation/screens/ventas_screen.dart';

class _ThrowingAuthRepo extends FakeAuthRepo {
  @override
  Future<AuthEntity> login(String correo, String contrasenia) async {
    throw Exception('internal failure');
  }
}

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
          PermisoEntity(permiso: 'Ventas', privilegio: 'Consultar'),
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
    ProductoEntity(
      idProducto: 3,
      nombreCategoria: 'Calibre 3',
      tipoProducto: 'Congelada',
      presentacion: 'Bandeja 3 kg',
      unidadMedida: 'bolsa',
      pesoUnidadKg: 3,
      precioCompra: 22000,
      precioVentaDetal: 30000,
      precioVentaMayorista: 27000,
      stockMinimo: 2,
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
    StockProductoEntity(
      idProducto: 3,
      nombreCategoria: 'Calibre 3',
      tipoProducto: 'Congelada',
      presentacion: 'Bandeja 3 kg',
      unidadMedida: 'bolsa',
      stockVendible: 0,
      stockVencido: 0,
      stockMinimo: 2,
      stockBajo: true,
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
    ClienteEntity(
      numeroDocumento: '1001',
      tipoDocumento: 'CC',
      nombreCliente: 'Alberto',
      estado: true,
    ),
    ClienteEntity(
      numeroDocumento: '1002',
      tipoDocumento: 'CC',
      nombreCliente: 'Ada',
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
  final DashboardResumenEntity? resumenFalso;
  FakeDashboardRepo([this.resumenFalso]);

  @override
  Future<DashboardResumenEntity> resumen() async =>
      resumenFalso ??
      const DashboardResumenEntity(
        ventasDia: ResumenVentasEntity(cantidad: 3, importe: 90000),
        ventasSemana: ResumenVentasEntity(cantidad: 8, importe: 240000),
        ventasMes: ResumenVentasEntity(cantidad: 12, importe: 360000),
        ventasAnio: ResumenVentasEntity(cantidad: 50, importe: 1500000),
        ingresosMes: 360000,
        costosMes: 200000,
        utilidadMes: 160000,
        top5Productos: [],
        alertasStockBajo: [],
        alertasVencimiento: [],
      );

  @override
  Future<ReporteVentasRango> ventasPorRango(String desde, String hasta) async =>
      ReporteVentasRango(
        desde: desde,
        hasta: hasta,
        agrupacion: 'diaria',
        periodos: const [],
        totales: const ReporteTotales(
          totalVentas: 0,
          totalImporte: 0,
          totalDetal: 0,
          totalMayorista: 0,
        ),
      );
}

class FakeProduccionRepo implements ProduccionRepository {
  static final _produccion = ProduccionEntity(
    idProduccion: 1,
    idLoteOrigen: 3,
    fechaProduccion: DateTime(2026, 12, 1),
    cantidadAProcesar: 12,
    estado: 'En proceso',
    numeroLote: 'LOTE-FRES-002-LOTE-MUY-LARGO-2026',
    usuario: 'Operador de producción',
  );

  @override
  Future<List<ProduccionEntity>> listar({
    String busqueda = '',
    String? estado,
  }) async => [_produccion];

  @override
  Future<ProduccionEntity> detalle(int id) async => _produccion;

  @override
  Future<ProduccionEntity> iniciar(Map<String, dynamic> datos) async =>
      _produccion;

  @override
  Future<ProduccionEntity> editar(int id, Map<String, dynamic> datos) async =>
      _produccion;

  @override
  Future<ProduccionEntity> registrarDetalles(
    int id,
    Map<String, dynamic> datos,
  ) async => _produccion;

  @override
  Future<ProduccionEntity> finalizar(
    int id,
    Map<String, dynamic> datos,
  ) async => _produccion;

  @override
  Future<ProduccionEntity> anular(int id) async => _produccion;
}

class FakeVentaRepo implements VentaRepository {
  bool simularStockInsuficiente = false;
  int llamadasCrear = 0;
  List<ItemVentaEntity> ultimosItems = [];
  String? ultimoDocumento;
  VentaEntity? detalleFalso;

  @override
  Future<List<VentaEntity>> listar({
    String busqueda = '',
    bool? estado,
  }) async => [];

  @override
  Future<VentaEntity> detalle(int id) async =>
      detalleFalso ?? _ventaFake(15000);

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
    ultimosItems = items;
    ultimoDocumento = numeroDocumento;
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
  Future<List<LoteDisponibleEntity>> listarLotes(int idProducto) async =>
      idProducto == 3
      ? []
      : [
          LoteDisponibleEntity(
            idLote: idProducto * 100,
            numeroLote: 'LOTE-00$idProducto',
            cantidadDisponible: idProducto == 1 ? 2 : 10,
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
  ThemeData? theme,
}) => MultiProvider(
  providers: providers,
  child: MaterialApp(theme: theme, home: child),
);

List<ChangeNotifierProvider> _allProviders({
  AuthProvider? authProvider,
  VentaProvider? ventaProvider,
  DashboardProvider? dashboardProvider,
  ProduccionProvider? produccionProvider,
}) => [
  ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
  ChangeNotifierProvider<AuthProvider>(
    create: (_) => authProvider ?? AuthProvider(FakeAuthRepo()),
  ),
  ChangeNotifierProvider<ProductoProvider>(
    create: (_) => ProductoProvider(FakeProductoRepo()),
  ),
  ChangeNotifierProvider<ProduccionProvider>(
    create: (_) =>
        produccionProvider ?? ProduccionProvider(FakeProduccionRepo()),
  ),
  ChangeNotifierProvider<ClienteProvider>(
    create: (_) => ClienteProvider(FakeClienteRepo()),
  ),
  ChangeNotifierProvider<VentaProvider>(
    create: (_) => ventaProvider ?? VentaProvider(FakeVentaRepo()),
  ),
  ChangeNotifierProvider<DashboardProvider>(
    create: (_) => dashboardProvider ?? DashboardProvider(FakeDashboardRepo()),
  ),
];

DashboardResumenEntity _dashboardResumen({
  required double ingresos,
  required double costos,
  required double utilidad,
  List<ProduccionRecienteEntity> produccionReciente = const [],
  List<Top5ProductoEntity> top5Productos = const [],
}) => DashboardResumenEntity(
  ventasDia: const ResumenVentasEntity(cantidad: 2, importe: 37000),
  ventasSemana: const ResumenVentasEntity(cantidad: 8, importe: 475000),
  ventasMes: const ResumenVentasEntity(cantidad: 20, importe: 1150000),
  ventasAnio: const ResumenVentasEntity(cantidad: 50, importe: 8500000),
  desgloseTipoVenta: const DesgloseTipoVentaEntity(
    detalCantidad: 12,
    detalImporte: 700000,
    mayoristaCantidad: 8,
    mayoristaImporte: 450000,
  ),
  ingresosMes: ingresos,
  costosMes: costos,
  utilidadMes: utilidad,
  produccionReciente: produccionReciente,
  top5Productos: top5Productos,
  alertasStockBajo: const [],
  alertasVencimiento: const [],
);

// ── Tests de Login ─────────────────────────────────────────────────────────

void main() {
  testWidgets('el login creado desde splash no conserva su BuildContext', (
    tester,
  ) async {
    final auth = AuthProvider(FakeAuthRepo());
    late Widget login;
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: Builder(
          builder: (context) {
            login = FresasApp.buildLoginStatic(context);
            return const SizedBox();
          },
        ),
      ),
    );

    await tester.pumpWidget(MaterialApp(home: login));
    expect(find.byType(LoginForm), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'admin@gmail.com');
    await tester.enterText(find.byType(TextFormField).last, 'fresas123');
    await tester.tap(find.text('Ingresar al sistema'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(auth.isAuthenticated, isTrue);
  });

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

  test(
    'AuthProvider.login muestra las primeras tres líneas del stack',
    () async {
      final provider = AuthProvider(_ThrowingAuthRepo());
      final ok = await provider.login('admin@gmail.com', 'fresas123');

      expect(ok, isFalse);
      expect(provider.error, contains('Error interno al iniciar sesión'));
      expect(
        provider.error!.split('\n').where((line) => line.startsWith('#')),
        hasLength(3),
      );
    },
  );

  testWidgets('Dashboard presenta montos completos y utilidad positiva', (
    tester,
  ) async {
    final provider = DashboardProvider(
      FakeDashboardRepo(
        _dashboardResumen(ingresos: 1150000, costos: 37000, utilidad: 1113000),
      ),
    );
    await tester.pumpWidget(
      _wrap(
        child: const DashboardScreen(),
        providers: _allProviders(dashboardProvider: provider),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining(r'$37.000'), findsWidgets);
    expect(find.textContaining(r'$1.150.000'), findsWidgets);
    expect(find.textContaining(r'$1.113.000'), findsWidgets);
    expect(find.textContaining(r'$37k'), findsNothing);
    expect(find.textContaining(r'$1.1M'), findsNothing);

    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.textContaining(r'$700.000'), findsWidgets);
    expect(find.textContaining(r'$450.000'), findsWidgets);
    expect(tester.takeException(), isNull);

    final negativeProvider = DashboardProvider(
      FakeDashboardRepo(
        _dashboardResumen(
          ingresos: 1150000,
          costos: 2263000,
          utilidad: -1113000,
        ),
      ),
    );
    await negativeProvider.cargarResumen();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      _wrap(
        child: DashboardScreen(key: UniqueKey()),
        providers: _allProviders(dashboardProvider: negativeProvider),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Utilidad'));
    await tester.pumpAndSettle();
    expect(negativeProvider.utilidadMesMostrada, 1175000);
    expect(find.text('Utilidad del mes: \$1.175.000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dashboard mantiene tarjetas horizontales en ancho móvil', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = DashboardProvider(
      FakeDashboardRepo(
        _dashboardResumen(
          ingresos: 450000,
          costos: 200000,
          utilidad: 250000,
          produccionReciente: const [
            ProduccionRecienteEntity(
              idProduccion: 1,
              estado: 'En proceso',
              cantidadAProcesar: 12,
              numeroLote: 'LOTE-FRES-002-LOTE-MUY-LARGO-2026',
              totalObtenido: 0,
              unidadMedida: 'bolsa',
            ),
          ],
          top5Productos: const [
            Top5ProductoEntity(
              idProducto: 1,
              nombreCategoria: 'Calibre 1',
              tipoProducto: 'Fresca',
              presentacion: 'Granel',
              unidadMedida: 'kg',
              cantidadVendida: 12,
              importeVendido: 120000,
            ),
          ],
        ),
      ),
    );

    await tester.pumpWidget(
      _wrap(
        child: const DashboardScreen(),
        providers: _allProviders(dashboardProvider: provider),
      ),
    );
    await tester.pumpAndSettle();
    for (
      var i = 0;
      i < 8 && find.textContaining('LOTE-FRES-002').evaluate().isEmpty;
      i++
    ) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('LOTE-FRES-002'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'producción reciente');

    await tester.drag(find.byType(ListView).first, const Offset(0, -1600));
    await tester.pumpAndSettle();
    expect(find.text('Calibre 1 Fresca'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Granel'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'catálogo destacado');
  });

  testWidgets('Producción conserva el encabezado y lote en horizontal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthProvider(FakeAuthRepo());
    await auth.login('admin@gmail.com', 'fresas123');

    await tester.pumpWidget(
      _wrap(
        child: const Scaffold(body: ProduccionScreen()),
        providers: _allProviders(
          authProvider: auth,
          produccionProvider: ProduccionProvider(FakeProduccionRepo()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Órdenes de producción'), findsOneWidget);
    expect(find.textContaining('LOTE-FRES-002'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home oculta módulos administrativos también en escritorio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthProvider(FakeAuthRepo());
    await auth.login('admin@gmail.com', 'fresas123');

    await tester.pumpWidget(
      _wrap(
        child: const HomeScreen(),
        providers: _allProviders(authProvider: auth),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Ventas'), findsWidgets);
    expect(find.text('Producción'), findsWidgets);
    expect(find.text('Productos'), findsNothing);
    expect(find.text('Clientes'), findsNothing);
    expect(find.text('Usuarios'), findsNothing);
  });

  testWidgets('Ventas carga clientes y conserva catálogo al editar la orden', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authProvider = AuthProvider(FakeAuthRepo());
    await authProvider.login('admin@gmail.com', 'fresas123');
    final ventaRepository = FakeVentaRepo();
    final ventaProvider = VentaProvider(ventaRepository);

    await tester.pumpWidget(
      _wrap(
        child: const Scaffold(body: VentasScreen()),
        providers: _allProviders(
          authProvider: authProvider,
          ventaProvider: ventaProvider,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'tabs de Ventas');
    await tester.tap(find.text('Registrar').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'catálogo del POS');

    expect(find.byKey(const ValueKey('pos-type-dropdown')), findsOneWidget);
    expect(find.text('Catálogo de fresas'), findsOneWidget);
    expect(find.text('Calibre 3 · Congelada · Bandeja 3 kg'), findsOneWidget);
    expect(find.text('Sin stock disponible'), findsOneWidget);
    expect(find.text('Orden activa'), findsOneWidget);
    expect(find.textContaining('Lote LOTE-001'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pos-client-dropdown')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'abrir selector de cliente');
    expect(find.textContaining('Alberto'), findsOneWidget);
    await tester.tap(find.textContaining('Alberto'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'seleccionar cliente');

    await tester.tap(find.text('Todo el stock').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'añadir todo el stock');
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      '2',
    );
    await tester.tap(find.byTooltip('Agregar lote').at(1));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'añadir otro producto');
    expect(find.text('2 ítems'), findsOneWidget);
    expect(find.textContaining('Calibre 1 · Fresca'), findsWidgets);

    final montoField = find.widgetWithText(TextFormField, 'Monto recibido');
    await tester.ensureVisible(montoField);
    await tester.enterText(montoField, '50000');
    await tester.ensureVisible(find.text('Registrar venta'));
    await tester.tap(find.text('Registrar venta'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'registrar venta');

    expect(ventaRepository.ultimoDocumento, '1001');
    expect(ventaRepository.ultimosItems, hasLength(2));
    expect(
      ventaRepository.ultimosItems.map((item) => item.idProducto).toSet(),
      {1, 2},
    );
    expect(find.text('0 ítems'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tipo en Ventas no desborda en temas claro y oscuro', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final theme in [ThemeData.light(), ThemeData.dark()]) {
      final authProvider = AuthProvider(FakeAuthRepo());
      await authProvider.login('admin@gmail.com', 'fresas123');
      await tester.pumpWidget(
        _wrap(
          child: const Scaffold(body: VentasScreen()),
          providers: _allProviders(authProvider: authProvider),
          theme: theme,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Registrar').last);
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byKey(const ValueKey('pos-type-dropdown'))).width,
        160,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Detalle de venta permite scroll sin overflow en móvil', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ventaRepository = FakeVentaRepo()
      ..detalleFalso = VentaEntity(
        idVenta: 15,
        numeroDocumento: '1001',
        nombreCliente: 'Cliente de prueba',
        tipoVenta: 'Detal',
        fechaVenta: DateTime(2026, 12, 1),
        totalPagar: 216000,
        estado: true,
        usuario: 'Operador',
        detalle: const [
          DetalleVentaEntity(
            idDetalleVenta: 1,
            idProducto: 3,
            idLote: 42,
            cantidad: 18,
            unidadMedida: 'bolsa',
            precioUnitario: 12000,
            presentacion: 'Bolsa de 1 kg',
            nombreCategoria: 'Calibre 3',
            numeroLote: 'LOTE-CONG-2026-001',
          ),
        ],
        pagos: const [
          PagoVentaEntity(metodo: 'Efectivo', montoRecibido: 216000),
        ],
      );
    final ventaProvider = VentaProvider(ventaRepository);
    final ventaParaLista = ventaRepository.detalleFalso!;

    await tester.pumpWidget(
      _wrap(
        child: const Scaffold(body: VentasScreen()),
        providers: _allProviders(ventaProvider: ventaProvider),
      ),
    );
    await tester.pumpAndSettle();
    ventaProvider.ventas = [ventaParaLista];
    ventaProvider.notifyListeners();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cliente de prueba'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Lote: LOTE-CONG-2026-001'), findsOneWidget);
    expect(find.text('Resumen financiero'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
