import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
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

// ─── Definición del menú ────────────────────────────────────
class _MenuItem {
  final String permiso;
  final String privilegio;
  final IconData icon;
  final IconData iconSelected;
  final String label;
  final Widget screen;

  const _MenuItem({
    required this.permiso,
    required this.privilegio,
    required this.icon,
    required this.iconSelected,
    required this.label,
    required this.screen,
  });
}

const _menuItems = [
  _MenuItem(
    permiso: 'Dashboard',
    privilegio: 'Consultar',
    icon: Icons.dashboard_outlined,
    iconSelected: Icons.dashboard,
    label: 'Dashboard',
    screen: DashboardScreen(),
  ),
  _MenuItem(
    permiso: 'Ventas',
    privilegio: 'Registrar',
    icon: Icons.point_of_sale_outlined,
    iconSelected: Icons.point_of_sale,
    label: 'Ventas',
    screen: VentasScreen(),
  ),
  _MenuItem(
    permiso: 'Productos',
    privilegio: 'Consultar',
    icon: Icons.inventory_2_outlined,
    iconSelected: Icons.inventory_2,
    label: 'Productos',
    screen: ProductosScreen(),
  ),
  _MenuItem(
    permiso: 'Producción',
    privilegio: 'Consultar',
    icon: Icons.blender_outlined,
    iconSelected: Icons.blender,
    label: 'Producción',
    screen: ProduccionScreen(),
  ),
  _MenuItem(
    permiso: 'Clientes',
    privilegio: 'Consultar',
    icon: Icons.people_outline,
    iconSelected: Icons.people,
    label: 'Clientes',
    screen: ClientesScreen(),
  ),
  _MenuItem(
    permiso: 'Usuarios',
    privilegio: 'Consultar',
    icon: Icons.manage_accounts_outlined,
    iconSelected: Icons.manage_accounts,
    label: 'Usuarios',
    screen: UsuariosScreen(),
  ),
];

// ─── Pantalla principal ─────────────────────────────────────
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

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final cs = Theme.of(context).colorScheme;
    final items = _accesibles(auth);

    if (items.isEmpty) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 56, color: cs.outlineVariant),
              const SizedBox(height: 12),
              const Text('Sin módulos asignados a este rol.'),
            ],
          ),
        ),
      );
    }

    final idx = _idx.clamp(0, items.length - 1);

    return Scaffold(
      appBar: _buildAppBar(context, auth, theme, items[idx].label, cs),
      body: LayoutBuilder(
        builder: (ctx, constraints) {
          if (constraints.maxWidth >= 600) {
            return _DesktopLayout(
              items: items,
              idx: idx,
              onSelect: (i) => setState(() => _idx = i),
            );
          }
          return items[idx].screen;
        },
      ),
      // Barra inferior solo en móvil (< 600 px)
      bottomNavigationBar: LayoutBuilder(
        builder: (ctx, constraints) {
          if (constraints.maxWidth >= 600) return const SizedBox.shrink();
          // Máximo 5 items en la barra inferior para no saturar
          final visibles = items.take(5).toList();
          final effectiveIdx = idx < visibles.length ? idx : 0;
          return NavigationBar(
            selectedIndex: effectiveIdx,
            onDestinationSelected: (i) => setState(() => _idx = i),
            destinations: visibles
                .map(
                  (m) => NavigationDestination(
                    icon: Icon(m.icon),
                    selectedIcon: Icon(m.iconSelected),
                    label: m.label,
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    AuthProvider auth,
    ThemeProvider theme,
    String title,
    ColorScheme cs,
  ) {
    return AppBar(
      title: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: ForesasColors.verdeOscuro,
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Icon(
              Icons.local_florist_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
          Text(title),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
            theme.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            size: 20,
          ),
          tooltip: 'Cambiar tema',
          onPressed: theme.toggle,
        ),
        _UserMenuButton(
          auth: auth,
          cs: cs,
          onPerfil: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const PerfilScreen())),
          onLogout: () => _logout(auth),
        ),
        const SizedBox(width: 6),
      ],
    );
  }
}

// ─── Layout escritorio ──────────────────────────────────────
class _DesktopLayout extends StatelessWidget {
  final List<_MenuItem> items;
  final int idx;
  final void Function(int) onSelect;

  const _DesktopLayout({
    required this.items,
    required this.idx,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        // Rail de navegación con logo y etiquetas
        SizedBox(
          width: 200,
          child: Material(
            color:
                Theme.of(context).navigationRailTheme.backgroundColor ??
                ForesasColors.blanco,
            child: Column(
              children: [
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final m = items[i];
                      final selected = i == idx;
                      return _RailTile(
                        icon: selected ? m.iconSelected : m.icon,
                        label: m.label,
                        selected: selected,
                        onTap: () => onSelect(i),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        VerticalDivider(width: 1, color: cs.outlineVariant),
        Expanded(child: items[idx].screen),
      ],
    );
  }
}

class _RailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RailTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Material(
        color: selected ? cs.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? cs.primary : cs.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                      color: selected ? cs.primary : cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Botón de menú de usuario ───────────────────────────────
class _UserMenuButton extends StatelessWidget {
  final AuthProvider auth;
  final ColorScheme cs;
  final VoidCallback onPerfil;
  final VoidCallback onLogout;

  const _UserMenuButton({
    required this.auth,
    required this.cs,
    required this.onPerfil,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final fotoUrl = auth.auth?.fotoUrl;

    return PopupMenuButton<String>(
      tooltip: 'Mi cuenta',
      icon: fotoUrl != null && fotoUrl.isNotEmpty
          ? CircleAvatar(
              radius: 15,
              backgroundImage: NetworkImage(fotoUrl),
              backgroundColor: cs.primaryContainer,
            )
          : CircleAvatar(
              radius: 15,
              backgroundColor: cs.primaryContainer,
              child: Text(
                auth.auth?.nombre.isNotEmpty == true
                    ? auth.auth!.nombre[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  color: cs.onPrimaryContainer,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          height: 56,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                auth.auth?.nombreCompleto ?? '',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              Text(
                auth.auth?.rol ?? '',
                style: const TextStyle(
                  fontSize: 11,
                  color: ForesasColors.textoSecundario,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'perfil',
          child: Row(
            children: [
              Icon(Icons.person_outline, size: 18),
              SizedBox(width: 10),
              Text('Mi perfil'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, size: 18),
              SizedBox(width: 10),
              Text('Cerrar sesión'),
            ],
          ),
        ),
      ],
      onSelected: (v) {
        if (v == 'perfil') onPerfil();
        if (v == 'logout') onLogout();
      },
    );
  }
}
