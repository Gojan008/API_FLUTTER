import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().cargarResumen();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<DashboardProvider>();
    final r = prov.resumen;

    if (prov.loading) return const FoLoadingState(label: 'Cargando dashboard…');

    if (r == null) {
      return FoEmptyState(
        icon: Icons.bar_chart_outlined,
        title: 'Sin datos',
        subtitle: prov.error ?? 'No se pudo cargar el resumen.',
        actionLabel: 'Reintentar',
        onAction: () => context.read<DashboardProvider>().cargarResumen(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<DashboardProvider>().cargarResumen(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Hoy ──────────────────────────────────────────
          const FoSectionHeader(title: 'Hoy'),
          // Wrap → 2 col en wide, 1 col en estrecho
          LayoutBuilder(
            builder: (ctx, bc) {
              final wide = bc.maxWidth >= 500;
              if (wide) {
                return Row(
                  children: [
                    Expanded(
                      child: FoStatCard(
                        label: 'Ventas del día',
                        value: r.ventasDia.cantidad.toString(),
                        sub: '\$${r.ventasDia.importe.toStringAsFixed(0)}',
                        icon: Icons.today,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FoStatCard(
                        label: 'Ventas del mes',
                        value: r.ventasMes.cantidad.toString(),
                        sub: '\$${r.ventasMes.importe.toStringAsFixed(0)}',
                        icon: Icons.calendar_month,
                        iconColor: ForesasColors.verdeNatural,
                        iconBg: const Color(0xFFD6EDDA),
                      ),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  FoStatCard(
                    label: 'Ventas del día',
                    value: r.ventasDia.cantidad.toString(),
                    sub: '\$${r.ventasDia.importe.toStringAsFixed(0)}',
                    icon: Icons.today,
                  ),
                  const SizedBox(height: 10),
                  FoStatCard(
                    label: 'Ventas del mes',
                    value: r.ventasMes.cantidad.toString(),
                    sub: '\$${r.ventasMes.importe.toStringAsFixed(0)}',
                    icon: Icons.calendar_month,
                    iconColor: ForesasColors.verdeNatural,
                    iconBg: const Color(0xFFD6EDDA),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // ── Mes en curso ─────────────────────────────────
          const FoSectionHeader(title: 'Mes en curso'),
          LayoutBuilder(
            builder: (ctx, bc) {
              final wide = bc.maxWidth >= 500;
              if (wide) {
                return Row(
                  children: [
                    Expanded(
                      child: FoStatCard(
                        label: 'Ingresos',
                        value: '\$${r.ingresosMes.toStringAsFixed(0)}',
                        icon: Icons.trending_up,
                        iconColor: ForesasColors.verdeNatural,
                        iconBg: const Color(0xFFD6EDDA),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FoStatCard(
                        label: 'Costos',
                        value: '\$${r.costosMes.toStringAsFixed(0)}',
                        icon: Icons.trending_down,
                        iconColor: ForesasColors.rosaFresa,
                        iconBg: ForesasColors.rosaFresaContainer,
                      ),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  FoStatCard(
                    label: 'Ingresos',
                    value: '\$${r.ingresosMes.toStringAsFixed(0)}',
                    icon: Icons.trending_up,
                    iconColor: ForesasColors.verdeNatural,
                    iconBg: const Color(0xFFD6EDDA),
                  ),
                  const SizedBox(height: 10),
                  FoStatCard(
                    label: 'Costos',
                    value: '\$${r.costosMes.toStringAsFixed(0)}',
                    icon: Icons.trending_down,
                    iconColor: ForesasColors.rosaFresa,
                    iconBg: ForesasColors.rosaFresaContainer,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),

          // Utilidad
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: r.utilidadMes >= 0
                      ? ForesasColors.verdeOscuroContainer
                      : const Color(0xFFFFDAD6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  r.utilidadMes >= 0
                      ? Icons.thumb_up_outlined
                      : Icons.thumb_down_outlined,
                  color: r.utilidadMes >= 0
                      ? ForesasColors.verdeOscuro
                      : const Color(0xFFBA1A1A),
                  size: 22,
                ),
              ),
              title: Text(
                'Utilidad: \$${r.utilidadMes.toStringAsFixed(0)}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: r.utilidadMes >= 0
                      ? ForesasColors.verdeOscuro
                      : const Color(0xFFBA1A1A),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Top 5 ────────────────────────────────────────
          if (r.top5Productos.isNotEmpty) ...[
            const FoSectionHeader(title: 'Top 5 productos del mes'),
            ...r.top5Productos.asMap().entries.map((e) {
              final p = e.value;
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: ForesasColors.verdeOscuroContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '${e.key + 1}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ForesasColors.verdeOscuro,
                        ),
                      ),
                    ),
                  ),
                  title: Text('${p.nombreCategoria} ${p.tipoProducto}'),
                  subtitle: Text(
                    p.presentacion,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ForesasColors.textoSecundario,
                    ),
                  ),
                  trailing: Text(
                    '${p.cantidadVendida.toStringAsFixed(1)} ${p.unidadMedida}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
          ],

          // ── Alertas stock bajo ────────────────────────────
          if (r.alertasStockBajo.isNotEmpty) ...[
            FoSectionHeader(
              title: 'Alertas de stock bajo',
              color: Theme.of(context).colorScheme.error,
            ),
            ...r.alertasStockBajo.map(
              (a) => Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFDAD6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.warning_amber,
                      color: Color(0xFFBA1A1A),
                      size: 20,
                    ),
                  ),
                  title: Text('${a.nombreCategoria} ${a.tipoProducto}'),
                  subtitle: Text(
                    'Stock: ${a.stockVendible} / mínimo: ${a.stockMinimo}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: ForesasColors.textoSecundario,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ── Lotes próximos a vencer ───────────────────────
          if (r.alertasVencimiento.isNotEmpty) ...[
            const FoSectionHeader(
              title: 'Lotes próximos a vencer',
              color: Color(0xFF8B4F00),
            ),
            ...r.alertasVencimiento.map(
              (a) => Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE0B2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.access_time,
                      color: Color(0xFF8B4F00),
                      size: 20,
                    ),
                  ),
                  title: Text(a.numeroLote),
                  subtitle: Text(
                    '${a.nombreCategoria} ${a.tipoProducto} · ${a.nombreUbicacion}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: ForesasColors.textoSecundario,
                    ),
                  ),
                  trailing: Text(
                    '${a.diasRestantes} día(s)',
                    style: const TextStyle(
                      color: Color(0xFF8B4F00),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
