import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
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
import 'presentation/providers/usuario_provider.dart';

import 'presentation/screens/login_screen.dart';
import 'presentation/screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeProvider = ThemeProvider();
  await themeProvider.load();
  runApp(FresasApp(themeProvider: themeProvider));
}

class FresasApp extends StatelessWidget {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  final ThemeProvider themeProvider;
  const FresasApp({super.key, required this.themeProvider});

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
          create: (_) => VentaProvider(VentaRepositoryImpl()),
        ),
        ChangeNotifierProvider(
          create: (_) => ClienteProvider(ClienteRepositoryImpl()),
        ),
        ChangeNotifierProvider(
          create: (_) => DashboardProvider(DashboardRepositoryImpl()),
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
          title: 'Fresas del Oriente',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: tp.mode,
          home: const _AppStart(),
          routes: {'/': (ctx) => const LoginScreen()},
          // Registrar el callback de 401 -> ir a Login
          builder: (context, child) {
            ApiClient.onUnauthorized = () {
              navigatorKey.currentState?.pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            };
            return child ?? const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

/// Widget de arranque: verifica sesión y redirige a Login o Home.
class _AppStart extends StatefulWidget {
  const _AppStart();

  @override
  State<_AppStart> createState() => _AppStartState();
}

class _AppStartState extends State<_AppStart> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final auth = context.read<AuthProvider>();
    await auth.checkSession();
    if (!mounted) return;
    if (auth.isAuthenticated) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
    } else {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
