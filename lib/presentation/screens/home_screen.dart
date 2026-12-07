// ignore_for_file: use_build_context_synchronously
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/app_routes.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/producto_provider.dart';
import '../providers/session_reset.dart';
import 'dashboard_screen.dart';
import 'ventas_screen.dart';
import 'produccion_screen.dart';
import 'perfil_screen.dart';

// ─── Definición del menú completo ────────────────────────────
class _MenuItem {
  final String permiso;
  final String privilegio;
  final IconData icon;
  final IconData iconSelected;
  final String label;
  final Widget screen;

  /// true = destino principal de la barra móvil
  final bool principal;

  const _MenuItem({
    required this.permiso,
    required this.privilegio,
    required this.icon,
    required this.iconSelected,
    required this.label,
    required this.screen,
    this.principal = false,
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
    principal: true,
  ),
  _MenuItem(
    permiso: 'Ventas',
    privilegio: 'Consultar',
    icon: Icons.point_of_sale_outlined,
    iconSelected: Icons.point_of_sale,
    label: 'Ventas',
    screen: VentasScreen(),
    principal: true,
  ),
  _MenuItem(
    permiso: 'Producción',
    privilegio: 'Consultar',
    icon: Icons.blender_outlined,
    iconSelected: Icons.blender,
    label: 'Producción',
    screen: ProduccionScreen(),
    principal: true,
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

  List<_MenuItem> _accesibles(AuthProvider auth) {
    return _menuItems
        .where((m) => auth.puede(m.permiso, m.privilegio))
        .toList();
  }

  /// Destinos principales accesibles (barra móvil): Dashboard · Ventas · Producción
  List<_MenuItem> _principales(List<_MenuItem> accesibles) =>
      accesibles.where((m) => m.principal).toList();

  /// Módulos secundarios accesibles (menú "Más" en el AppBar móvil)
  List<_MenuItem> _secundarios(List<_MenuItem> accesibles) =>
      accesibles.where((m) => !m.principal).toList();

  Future<void> _logout(AuthProvider auth) async {
    await cerrarSesionYLimpiar(context, auth);
    if (!mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  void _abrir(int i) {
    setState(() => _idx = i);
    // Cuando se navega a Ventas, refrescar el stock para que el POS
    // muestre inmediatamente los lotes recién producidos.
    final items = _accesibles(context.read<AuthProvider>());
    if (i < items.length && items[i].label == 'Ventas') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<ProductoProvider>().cargarStock();
        }
      });
    }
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
      appBar: _buildAppBar(context, auth, theme, items, idx, cs),
      body: LayoutBuilder(
        builder: (ctx, constraints) {
          if (constraints.maxWidth >= 600) {
            // ── ESCRITORIO / WEB: navegación completa RBAC, intacta ──
            return _DesktopLayout(items: items, idx: idx, onSelect: _abrir);
          }
          // ── MÓVIL: contenido del módulo seleccionado ──
          return items[idx].screen;
        },
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (ctx, constraints) {
          if (constraints.maxWidth >= 600) return const SizedBox.shrink();
          // ── MÓVIL: barra inferior FIJA con los 3 destinos principales
          // (Dashboard · Ventas · Producción) filtrados por permiso Consultar.
          // Los módulos restantes se abren desde el menú "Más" del AppBar.
          final principales = _principales(items);
          final effectiveIdx = items[idx].principal
              ? principales.indexOf(items[idx])
              : -1; // -1 → sin selección (estamos en un módulo secundario)
          return NavigationBar(
            selectedIndex: effectiveIdx < 0 ? 0 : effectiveIdx,
            onDestinationSelected: (i) {
              if (i < principales.length) {
                _abrir(items.indexOf(principales[i]));
              }
            },
            destinations: principales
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
    List<_MenuItem> items,
    int idx,
    ColorScheme cs,
  ) {
    final isWide = MediaQuery.of(context).size.width >= 600;
    final secundarios = _secundarios(items);

    return AppBar(
      title: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(
              Icons.local_florist_rounded,
              size: 16,
              color: cs.primary,
            ),
          ),
          Flexible(
            child: Text(items[idx].label, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      actions: [
        // ── Menú "Más módulos" — solo en móvil, con los secundarios ──
        if (!isWide && secundarios.isNotEmpty)
          PopupMenuButton<int>(
            icon: const Icon(Icons.apps, size: 22),
            tooltip: 'Más módulos',
            color: cs.surface,
            onSelected: (i) => _abrir(i),
            itemBuilder: (_) => secundarios
                .map(
                  (m) => PopupMenuItem<int>(
                    value: items.indexOf(m),
                    child: Row(
                      children: [
                        Icon(m.icon, size: 18, color: cs.primary),
                        const SizedBox(width: 10),
                        Text(m.label),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 200,
          child: Material(
            color:
                Theme.of(context).navigationRailTheme.backgroundColor ??
                Colors.white,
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
        Expanded(child: SizedBox.expand(child: items[idx].screen)),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                  color: selected
                      ? cs.primary
                      : isDark
                      ? ForesasColors.textoSecundarioOscuro
                      : ForesasColors.seleccionActiva,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                      color: selected
                          ? cs.primary
                          : isDark
                          ? ForesasColors.textoSecundarioOscuro
                          : ForesasColors.seleccionActiva,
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
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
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
