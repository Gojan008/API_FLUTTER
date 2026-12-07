import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/app_routes.dart';
import 'core/app_theme.dart';

import 'data/repositories/auth_repository_impl.dart';
import 'data/repositories/producto_repository_impl.dart';
import 'data/repositories/venta_repository_impl.dart';
import 'data/repositories/cliente_repository_impl.dart';
import 'data/repositories/dashboard_repository_impl.dart';
import 'data/repositories/produccion_repository_impl.dart';
import 'data/repositories/usuario_repository_impl.dart';

import 'presentation/providers/theme_provider.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/recuperacion_provider.dart';
import 'presentation/providers/producto_provider.dart';
import 'presentation/providers/venta_provider.dart';
import 'presentation/providers/cliente_provider.dart';
import 'presentation/providers/dashboard_provider.dart';
import 'presentation/providers/produccion_provider.dart';
import 'presentation/providers/session_reset.dart';
import 'presentation/providers/usuario_provider.dart';

import 'presentation/authentication/screens/login_screen.dart';
import 'presentation/authentication/screens/splash_screen.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/recuperar_clave_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeProvider = ThemeProvider();
  await themeProvider.load();
  runApp(FresasApp(themeProvider: themeProvider));
}

class FresasApp extends StatelessWidget {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static bool _handlingUnauthorized = false;

  final ThemeProvider themeProvider;
  const FresasApp({super.key, required this.themeProvider});

  /// Construye el login mientras el contexto del provider sigue activo.
  static Widget buildLoginStatic(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final limpiarSesion = prepararLimpiezaDeSesion(context);
    return LoginScreen(
      onLoginSubmit: (email, password) async {
        final navigator = navigatorKey.currentState;
        final ok = await auth.login(email, password);
        if (!ok) {
          return auth.errorMessage ??
              'Credenciales inválidas o error de conexión';
        }
        limpiarSesion();
        if (navigator != null && navigator.mounted) {
          navigator.pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const HomeScreen()),
            (_) => false,
          );
        }
        return null;
      },
      onForgotPassword: () {
        navigatorKey.currentState?.pushNamed(AppRoutes.passwordRecovery);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(AuthRepositoryImpl()),
        ),
        ChangeNotifierProvider(
          create: (_) => RecuperacionProvider(AuthRepositoryImpl()),
        ),
        ChangeNotifierProvider(
          create: (_) => ProductoProvider(ProductoRepositoryImpl()),
        ),
        ChangeNotifierProvider(
          create: (_) => DashboardProvider(DashboardRepositoryImpl()),
        ),
        // VentaProvider recibe referencia al DashboardProvider para
        // refrescarlo automáticamente al crear o anular una venta.
        ChangeNotifierProxyProvider<DashboardProvider, VentaProvider>(
          create: (_) => VentaProvider(VentaRepositoryImpl()),
          update: (_, dash, venta) {
            final currentVenta = venta ?? VentaProvider(VentaRepositoryImpl());
            currentVenta.dashboardProvider = dash;
            return currentVenta;
          },
        ),
        ChangeNotifierProvider(
          create: (_) => ClienteProvider(ClienteRepositoryImpl()),
        ),
        ChangeNotifierProvider(
          create: (_) => ProduccionProvider(ProduccionRepositoryImpl()),
        ),
        ChangeNotifierProvider(
          create: (_) => UsuarioRolProvider(UsuarioRepositoryImpl()),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (_, tp, child) => MaterialApp(
          navigatorKey: navigatorKey,
          routes: {
            AppRoutes.login: buildLoginStatic,
            AppRoutes.passwordRecovery: (_) => const RecuperarClaveScreen(),
          },
          initialRoute: '/',
          title: 'Fresas del Oriente',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: tp.mode,
          home: const _AppStart(),
          builder: (context, child) {
            ApiClient.onUnauthorized = () {
              unawaited(_handleUnauthorized(context));
            };
            return child ?? const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  static Future<void> _handleUnauthorized(BuildContext context) async {
    if (_handlingUnauthorized) return;
    _handlingUnauthorized = true;
    try {
      await cerrarSesionYLimpiar(context, context.read<AuthProvider>());
    } catch (e, stackTrace) {
      debugPrint('No se pudo limpiar la sesión expirada: $e\n$stackTrace');
    } finally {
      _handlingUnauthorized = false;
      navigatorKey.currentState?.pushNamedAndRemoveUntil(
        AppRoutes.login,
        (_) => false,
      );
    }
  }
}

class _AppStart extends StatefulWidget {
  const _AppStart();

  @override
  State<_AppStart> createState() => _AppStartState();
}

class _AppStartState extends State<_AppStart> {
  Future<bool> _checkSession() async {
    final auth = context.read<AuthProvider>();
    await auth.checkSession();
    return auth.isAuthenticated;
  }

  @override
  Widget build(BuildContext context) {
    return _Splash(
      checkSession: _checkSession,
      dashboardScreen: const HomeScreen(),
    );
  }
}

/// Envoltorio del splash que resuelve el login con el contexto
/// correcto (dentro del MultiProvider).
class _Splash extends StatelessWidget {
  final Future<bool> Function() checkSession;
  final Widget dashboardScreen;

  const _Splash({required this.checkSession, required this.dashboardScreen});

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (ctx) => SplashScreen(
        checkSession: checkSession,
        loginScreen: FresasApp.buildLoginStatic(ctx),
        dashboardScreen: dashboardScreen,
      ),
    );
  }
}
