import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';
import 'ventas_screen.dart';
import 'productos_screen.dart';
import 'produccion_screen.dart';
import 'clientes_screen.dart';
import 'usuarios_screen.dart';
import 'perfil_screen.dart';

/// Entrada de menú lateral.
class _MenuItem {
  final String permiso;
  final String privilegio;
  final IconData icon;
  final String label;
  final Widget screen;

  const _MenuItem({
    required this.permiso,
    required this.privilegio,
    required this.icon,
    required this.label,
    required this.screen,
  });
}

// Dashboard primero → es la pantalla inicial (_idx = 0)
const _menuItems = [
  _MenuItem(
    permiso: 'Dashboard',
    privilegio: 'Consultar',
    icon: Icons.dashboard_outlined,
    label: 'Dashboard',
    screen: DashboardScreen(),
  ),
  _MenuItem(
    permiso: 'Ventas',
    privilegio: 'Registrar',
    icon: Icons.point_of_sale,
    label: 'Ventas',
    screen: VentasScreen(),
  ),
  _MenuItem(
    permiso: 'Productos',
    privilegio: 'Consultar',
    icon: Icons.inventory_2_outlined,
    label: 'Productos / Stock',
    screen: ProductosScreen(),
  ),
  _MenuItem(
    permiso: 'Producción',
    privilegio: 'Consultar',
    icon: Icons.blender_outlined,
    label: 'Producción',
    screen: ProduccionScreen(),
  ),
  _MenuItem(
    permiso: 'Clientes',
    privilegio: 'Consultar',
    icon: Icons.people_outline,
    label: 'Clientes',
    screen: ClientesScreen(),
  ),
  _MenuItem(
    permiso: 'Usuarios',
    privilegio: 'Consultar',
    icon: Icons.manage_accounts,
    label: 'Usuarios / Roles',
    screen: UsuariosScreen(),
  ),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _idx = 0;

  List<_MenuItem> _accesibles(AuthProvider auth) =>
      _menuItems.where((m) => auth.puede(m.permiso, m.privilegio)).toList();

  Future<void> _logout(AuthProvider auth) async {
    await auth.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _irAPerfil() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const PerfilScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final cs = Theme.of(context).colorScheme;
    final items = _accesibles(auth);

    if (items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Fresas del Oriente')),
        body: const Center(child: Text('Sin módulos asignados a tu rol.')),
      );
    }

    final idx = _idx.clamp(0, items.length - 1);

    return Scaffold(
      appBar: AppBar(
        title: Text(items[idx].label),
        actions: [
          // Toggle claro/oscuro
          IconButton(
            icon: Icon(theme.isDark ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'Cambiar tema',
            onPressed: theme.toggle,
          ),
          // Avatar → abre menú con Perfil y Cerrar sesión
          PopupMenuButton<String>(
            icon: _AvatarIcon(auth: auth, cs: cs),
            tooltip: 'Mi cuenta',
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      auth.auth?.nombreCompleto ?? '',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      auth.auth?.rol ?? '',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'perfil',
                child: Row(
                  children: [
                    Icon(Icons.person_outline),
                    SizedBox(width: 8),
                    Text('Mi perfil'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 8),
                    Text('Cerrar sesión'),
                  ],
                ),
              ),
            ],
            onSelected: (v) {
              if (v == 'logout') _logout(auth);
              if (v == 'perfil') _irAPerfil();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 600) {
            return Row(
              children: [
                NavigationRail(
                  selectedIndex: idx,
                  onDestinationSelected: (i) => setState(() => _idx = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: items
                      .map(
                        (m) => NavigationRailDestination(
                          icon: Icon(m.icon),
                          label: Text(m.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: items[idx].screen),
              ],
            );
          }
          return items[idx].screen;
        },
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 600) return const SizedBox.shrink();
          return NavigationBar(
            selectedIndex: idx,
            onDestinationSelected: (i) => setState(() => _idx = i),
            destinations: items
                .map(
                  (m) =>
                      NavigationDestination(icon: Icon(m.icon), label: m.label),
                )
                .toList(),
          );
        },
      ),
    );
  }
}

/// Avatar circular con foto o iniciales.
class _AvatarIcon extends StatelessWidget {
  final AuthProvider auth;
  final ColorScheme cs;
  const _AvatarIcon({required this.auth, required this.cs});

  @override
  Widget build(BuildContext context) {
    final fotoUrl = auth.auth?.fotoUrl;
    if (fotoUrl != null && fotoUrl.isNotEmpty) {
      return CircleAvatar(
        radius: 16,
        backgroundImage: NetworkImage(fotoUrl),
        backgroundColor: cs.primaryContainer,
      );
    }
    return CircleAvatar(
      radius: 16,
      backgroundColor: cs.primaryContainer,
      child: Text(
        auth.auth?.nombre.isNotEmpty == true
            ? auth.auth!.nombre[0].toUpperCase()
            : '?',
        style: TextStyle(color: cs.onPrimaryContainer, fontSize: 13),
      ),
    );
  }
}
