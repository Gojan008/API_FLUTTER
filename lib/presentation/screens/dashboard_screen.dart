import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/dashboard_provider.dart';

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
    final cs = Theme.of(context).colorScheme;
    final r = prov.resumen;

    if (prov.loading) return const Center(child: CircularProgressIndicator());
    if (r == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(prov.error ?? 'Sin datos'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () =>
                  context.read<DashboardProvider>().cargarResumen(),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<DashboardProvider>().cargarResumen(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Resumen del día ──
          _SectionTitle(title: 'Hoy'),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Ventas del día',
                  value: r.ventasDia.cantidad.toString(),
                  sub: '\$${r.ventasDia.importe.toStringAsFixed(0)}',
                  icon: Icons.today,
                  color: cs.primaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Ventas del mes',
                  value: r.ventasMes.cantidad.toString(),
                  sub: '\$${r.ventasMes.importe.toStringAsFixed(0)}',
                  icon: Icons.calendar_month,
                  color: cs.secondaryContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Ingresos vs Costos ──
          _SectionTitle(title: 'Mes en curso'),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Ingresos',
                  value: '\$${r.ingresosMes.toStringAsFixed(0)}',
                  icon: Icons.trending_up,
                  color: cs.tertiaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Costos',
                  value: '\$${r.costosMes.toStringAsFixed(0)}',
                  icon: Icons.trending_down,
                  color: cs.errorContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(
                r.utilidadMes >= 0
                    ? Icons.thumb_up_outlined
                    : Icons.thumb_down_outlined,
                color: r.utilidadMes >= 0 ? Colors.green : cs.error,
              ),
              title: Text(
                'Utilidad: \$${r.utilidadMes.toStringAsFixed(0)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: r.utilidadMes >= 0 ? Colors.green : cs.error,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Top 5 ──
          if (r.top5Productos.isNotEmpty) ...[
            _SectionTitle(title: 'Top 5 productos del mes'),
            ...r.top5Productos.map(
              (p) => ListTile(
                dense: true,
                leading: CircleAvatar(
                  backgroundColor: cs.primaryContainer,
                  child: Text(
                    '${r.top5Productos.indexOf(p) + 1}',
                    style: TextStyle(color: cs.onPrimaryContainer),
                  ),
                ),
                title: Text('${p.nombreCategoria} ${p.tipoProducto}'),
                subtitle: Text(p.presentacion),
                trailing: Text(
                  '${p.cantidadVendida.toStringAsFixed(1)} ${p.unidadMedida}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ── Alertas ──
          if (r.alertasStockBajo.isNotEmpty) ...[
            _SectionTitle(title: 'Alertas de stock bajo', color: cs.error),
            ...r.alertasStockBajo.map(
              (a) => ListTile(
                dense: true,
                leading: Icon(Icons.warning_amber, color: cs.error),
                title: Text('${a.nombreCategoria} ${a.tipoProducto}'),
                subtitle: Text(
                  'Stock: ${a.stockVendible} / mínimo: ${a.stockMinimo}',
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          if (r.alertasVencimiento.isNotEmpty) ...[
            _SectionTitle(
              title: 'Lotes próximos a vencer',
              color: Colors.orange,
            ),
            ...r.alertasVencimiento.map(
              (a) => ListTile(
                dense: true,
                leading: const Icon(Icons.access_time, color: Colors.orange),
                title: Text(a.numeroLote),
                subtitle: Text(
                  '${a.nombreCategoria} ${a.tipoProducto} · ${a.nombreUbicacion}',
                ),
                trailing: Text(
                  '${a.diasRestantes} día(s)',
                  style: const TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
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

class _SectionTitle extends StatelessWidget {
  final String title;
  final Color? color;
  const _SectionTitle({required this.title, this.color});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.bold, color: color),
    ),
  );
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    this.sub,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12)),
                  Text(
                    value,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  if (sub != null)
                    Text(sub!, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
