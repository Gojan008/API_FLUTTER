// ignore_for_file: use_build_context_synchronously
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../domain/entities/dashboard_entity.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/widgets.dart';

// ══════════════════════════════════════════════════════════════
// Pantalla principal del Dashboard
// ══════════════════════════════════════════════════════════════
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

  void _abrirReporte() => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ReporteFechasSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<DashboardProvider>();
    final r = prov.resumen;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (prov.loading) {
      return const FoLoadingState(label: 'Cargando dashboard…');
    }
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
      color: ForesasColors.verdeOscuro,
      onRefresh: () => context.read<DashboardProvider>().cargarResumen(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // ── 1. Selector de periodo + botón reporte ──────────
          _SelectorPeriodo(isDark: isDark),
          const SizedBox(height: 14),

          // ── 2. Ventas agregadas por periodo ─────────────────
          const FoSectionHeader(title: 'Ventas por periodo'),
          _GraficaPeriodos(
            resumen: r,
            periodoSeleccionado: prov.periodo,
            onSeleccionar: prov.setPeriodo,
          ),
          const SizedBox(height: 14),

          // ── 3. Ingresos · Costos · Utilidad ─────────────────
          const FoSectionHeader(title: 'Financiero del mes'),
          _GraficaFinanciera(
            ingresos: r.ingresosMes,
            costos: r.costosMes,
            utilidad: prov.utilidadMesMostrada,
            isDark: isDark,
          ),
          const SizedBox(height: 14),

          // ── 4. Tendencia diaria para la semana ───────────────
          if (prov.periodo == PeriodoDashboard.semana &&
              r.tendencia7dias.isNotEmpty) ...[
            FoSectionHeader(
              title: 'Tendencia de ventas de la semana',
              trailing: TextButton.icon(
                icon: const Icon(Icons.date_range_outlined, size: 15),
                label: const Text('Reporte'),
                style: TextButton.styleFrom(
                  foregroundColor: ForesasColors.verdeOscuro,
                ),
                onPressed: _abrirReporte,
              ),
            ),
            _GraficaTendencia(puntos: r.tendencia7dias, isDark: isDark),
            const SizedBox(height: 14),
          ],

          // ── 5. Stock: Fresca vs Congelada ────────────────────
          const FoSectionHeader(title: 'Stock actual'),
          _filaResponsive(
            _StockCard(
              label: 'Fresa Fresca',
              vendible: r.stockFresca.vendible,
              vencido: r.stockFresca.vencido,
              unidad: 'kg',
              color: ForesasColors.verdeNatural,
              colorFondo: const Color(0xFFD6EDDA),
              icon: Icons.eco_outlined,
            ),
            _StockCard(
              label: 'Fresa Congelada',
              vendible: r.stockCongelada.vendible,
              vencido: r.stockCongelada.vencido,
              unidad: 'bol.',
              color: const Color(0xFF1565C0),
              colorFondo: const Color(0xFFBBDEFB),
              icon: Icons.ac_unit,
            ),
          ),
          const SizedBox(height: 10),
          // Gráfica de distribución stock
          _GraficaStock(
            fresca: r.stockFresca.vendible,
            congelada: r.stockCongelada.vendible,
            isDark: isDark,
          ),
          const SizedBox(height: 14),

          // ── 6. Desglose Detal / Mayorista ───────────────────
          if (r.ventasMes.cantidad > 0) ...[
            const FoSectionHeader(title: 'Desglose del mes'),
            _GraficaDesglose(
              detal: r.desgloseTipoVenta.detalImporte,
              detalCantidad: r.desgloseTipoVenta.detalCantidad,
              mayorista: r.desgloseTipoVenta.mayoristaImporte,
              mayoristaCantidad: r.desgloseTipoVenta.mayoristaCantidad,
              isDark: isDark,
            ),
            const SizedBox(height: 14),
          ],

          // ── 7. Producción reciente ───────────────────────────
          if (r.produccionReciente.isNotEmpty) ...[
            const FoSectionHeader(title: 'Producción reciente'),
            ...r.produccionReciente.map(_produccionTile),
            const SizedBox(height: 14),
          ],

          // ── 8. Top 5 productos ───────────────────────────────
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
                  title: Text(
                    '${p.nombreCategoria} ${p.tipoProducto}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    p.presentacion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ForesasColors.textoSecundario,
                    ),
                  ),
                  trailing: SizedBox(
                    width: 76,
                    child: Text(
                      '${p.cantidadVendida.toStringAsFixed(1)} ${p.unidadMedida}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 14),
          ],

          // ── 9. Alertas stock bajo ────────────────────────────
          if (r.alertasStockBajo.isNotEmpty) ...[
            FoSectionHeader(
              title: 'Stock bajo',
              color: ForesasColors.rosaFresa,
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
                      color: ForesasColors.rosaFresaContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.warning_amber,
                      color: ForesasColors.rosaFresa,
                      size: 20,
                    ),
                  ),
                  title: Text('${a.nombreCategoria} ${a.tipoProducto}'),
                  subtitle: Text(
                    'Stock: ${a.stockVendible.toStringAsFixed(1)}'
                    ' / mín: ${a.stockMinimo.toStringAsFixed(1)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: ForesasColors.textoSecundario,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // ── 10. Lotes próximos a vencer ──────────────────────
          if (r.alertasVencimiento.isNotEmpty) ...[
            const FoSectionHeader(
              title: 'Próximos a vencer',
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
                    '${a.nombreCategoria} · ${a.nombreUbicacion}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: ForesasColors.textoSecundario,
                    ),
                  ),
                  trailing: SizedBox(
                    width: 72,
                    child: Text(
                      '${a.diasRestantes} día(s)',
                      style: const TextStyle(
                        color: Color(0xFF8B4F00),
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

  // ── Helpers de UI ────────────────────────────────────────────
  Widget _produccionTile(ProduccionRecienteEntity p) {
    final color = p.estado == 'Finalizada'
        ? ForesasColors.verdeOscuro
        : p.estado == 'En proceso'
        ? const Color(0xFF8B4F00)
        : ForesasColors.textoSecundario;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: ForesasColors.verdeOscuroContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.blender_outlined,
            color: ForesasColors.verdeOscuro,
            size: 20,
          ),
        ),
        title: Text(
          'Lote ${p.numeroLote} · ${p.cantidadAProcesar.toStringAsFixed(1)} kg',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          p.merma != null
              ? '${p.estado} · Merma: ${p.merma!.toStringAsFixed(1)} kg'
              : p.estado,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: color),
        ),
        trailing: SizedBox(
          width: 60,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                p.totalObtenido.toStringAsFixed(0),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              Text(
                p.unidadMedida,
                style: const TextStyle(
                  fontSize: 11,
                  color: ForesasColors.textoSecundario,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filaResponsive(Widget a, Widget b) => LayoutBuilder(
    builder: (_, constraints) {
      if (constraints.maxWidth >= 480) {
        return Row(
          children: [
            Expanded(child: a),
            const SizedBox(width: 10),
            Expanded(child: b),
          ],
        );
      }
      return Column(children: [a, const SizedBox(height: 10), b]);
    },
  );
}

String _formatCop(double value) {
  final rounded = value.round();
  final digits = rounded.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '${rounded < 0 ? '-\$' : '\$'}$digits';
}

class _PeriodoDato {
  final PeriodoDashboard periodo;
  final String label;
  final ResumenVentasEntity resumen;

  const _PeriodoDato(this.periodo, this.label, this.resumen);
}

class _GraficaPeriodos extends StatelessWidget {
  final DashboardResumenEntity resumen;
  final PeriodoDashboard periodoSeleccionado;
  final ValueChanged<PeriodoDashboard> onSeleccionar;

  const _GraficaPeriodos({
    required this.resumen,
    required this.periodoSeleccionado,
    required this.onSeleccionar,
  });

  @override
  Widget build(BuildContext context) {
    final datos = [
      _PeriodoDato(PeriodoDashboard.dia, 'Hoy', resumen.ventasDia),
      _PeriodoDato(PeriodoDashboard.semana, 'Semana', resumen.ventasSemana),
      _PeriodoDato(PeriodoDashboard.mes, 'Mes', resumen.ventasMes),
      _PeriodoDato(PeriodoDashboard.anio, 'Año', resumen.ventasAnio),
    ];
    final seleccionado = datos.indexWhere(
      (dato) => dato.periodo == periodoSeleccionado,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          children: [
            SizedBox(
              height: 118,
              width: double.infinity,
              child: CustomPaint(
                painter: _PeriodoBarPainter(
                  valores: datos.map((dato) => dato.resumen.importe).toList(),
                  seleccionado: seleccionado,
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: datos.map((dato) {
                final selected = dato.periodo == periodoSeleccionado;
                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onSeleccionar(dato.periodo),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          Text(
                            dato.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: selected
                                  ? ForesasColors.verdeOscuro
                                  : ForesasColors.textoSecundario,
                            ),
                          ),
                          Text(
                            '${dato.resumen.cantidad} ventas',
                            style: const TextStyle(
                              fontSize: 10,
                              color: ForesasColors.textoSecundario,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _formatCop(dato.resumen.importe),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? ForesasColors.verdeOscuro
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodoBarPainter extends CustomPainter {
  final List<double> valores;
  final int seleccionado;

  const _PeriodoBarPainter({required this.valores, required this.seleccionado});

  @override
  void paint(Canvas canvas, Size size) {
    if (valores.isEmpty) return;
    final maxValue = valores.fold<double>(0, math.max);
    final plotHeight = size.height - 8;
    final slotWidth = size.width / valores.length;
    final barWidth = slotWidth * 0.46;
    final grid = Paint()
      ..color = ForesasColors.textoSecundario.withAlpha(35)
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final y = plotHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (maxValue <= 0) return;

    for (var i = 0; i < valores.length; i++) {
      final barHeight = (valores[i] / maxValue * (plotHeight - 8)).clamp(
        0.0,
        plotHeight,
      );
      final left = slotWidth * i + (slotWidth - barWidth) / 2;
      final rect = Rect.fromLTWH(
        left,
        plotHeight - barHeight,
        barWidth,
        barHeight,
      );
      final paint = Paint()
        ..color = i == seleccionado
            ? ForesasColors.verdeOscuro
            : ForesasColors.verdeNatural.withAlpha(170);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PeriodoBarPainter oldDelegate) =>
      oldDelegate.seleccionado != seleccionado ||
      !listEquals(oldDelegate.valores, valores);
}

class _GraficaFinanciera extends StatefulWidget {
  final double ingresos;
  final double costos;
  final double utilidad;
  final bool isDark;

  const _GraficaFinanciera({
    required this.ingresos,
    required this.costos,
    required this.utilidad,
    required this.isDark,
  });

  @override
  State<_GraficaFinanciera> createState() => _GraficaFinancieraState();
}

class _GraficaFinancieraState extends State<_GraficaFinanciera> {
  int _seleccionado = 0;

  @override
  Widget build(BuildContext context) {
    final datos = [
      ('Ingresos', widget.ingresos, ForesasColors.verdeNatural),
      ('Costos', widget.costos, ForesasColors.rosaFresa),
      (
        'Utilidad',
        widget.utilidad,
        widget.utilidad < 0 ? ForesasColors.rosaFresa : const Color(0xFF1565C0),
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${datos[_seleccionado].$1} del mes: '
                '${_formatCop(datos[_seleccionado].$2)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            SizedBox(
              height: 128,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final slot =
                        details.localPosition.dx / constraints.maxWidth;
                    setState(
                      () => _seleccionado = (slot * datos.length).floor().clamp(
                        0,
                        datos.length - 1,
                      ),
                    );
                  },
                  child: CustomPaint(
                    painter: _FinancieraBarPainter(
                      valores: datos.map((dato) => dato.$2).toList(),
                      colores: datos.map((dato) => dato.$3).toList(),
                      seleccionado: _seleccionado,
                      isDark: widget.isDark,
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: List.generate(datos.length, (index) {
                final dato = datos[index];
                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _seleccionado = index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: dato.$3,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  dato.$1,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: _seleccionado == index
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _formatCop(dato.$2),
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _FinancieraBarPainter extends CustomPainter {
  final List<double> valores;
  final List<Color> colores;
  final int seleccionado;
  final bool isDark;

  const _FinancieraBarPainter({
    required this.valores,
    required this.colores,
    required this.seleccionado,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (valores.isEmpty) return;
    final minimum = math.min(0.0, valores.reduce(math.min));
    final maximum = math.max(0.0, valores.reduce(math.max));
    final range = maximum - minimum;
    final inset = 8.0;
    final plotHeight = size.height - inset * 2;
    final baseline = inset + (maximum / (range == 0 ? 1 : range)) * plotHeight;
    final slotWidth = size.width / valores.length;
    final barWidth = slotWidth * 0.42;
    final grid = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withAlpha(22)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, baseline),
      Offset(size.width, baseline),
      Paint()
        ..color = ForesasColors.textoSecundario.withAlpha(100)
        ..strokeWidth = 1.2,
    );
    for (var i = 1; i <= 3; i++) {
      final y = inset + plotHeight * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    if (range == 0) return;
    for (var i = 0; i < valores.length; i++) {
      final valueY = inset + ((maximum - valores[i]) / range) * plotHeight;
      final top = math.min(valueY, baseline);
      final height = (valueY - baseline).abs();
      if (height <= 0) continue;
      final rect = Rect.fromLTWH(
        slotWidth * i + (slotWidth - barWidth) / 2,
        top,
        barWidth,
        height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        Paint()..color = colores[i].withAlpha(i == seleccionado ? 255 : 190),
      );
    }
  }

  @override
  bool shouldRepaint(_FinancieraBarPainter oldDelegate) =>
      !listEquals(oldDelegate.valores, valores) ||
      !listEquals(oldDelegate.colores, colores) ||
      oldDelegate.seleccionado != seleccionado ||
      oldDelegate.isDark != isDark;
}

class _GraficaDesglose extends StatefulWidget {
  final double detal;
  final int detalCantidad;
  final double mayorista;
  final int mayoristaCantidad;
  final bool isDark;

  const _GraficaDesglose({
    required this.detal,
    required this.detalCantidad,
    required this.mayorista,
    required this.mayoristaCantidad,
    required this.isDark,
  });

  @override
  State<_GraficaDesglose> createState() => _GraficaDesgloseState();
}

class _GraficaDesgloseState extends State<_GraficaDesglose> {
  int _seleccionado = 0;

  @override
  Widget build(BuildContext context) {
    final importes = [widget.detal, widget.mayorista];
    final cantidades = [widget.detalCantidad, widget.mayoristaCantidad];
    final total = importes[0] + importes[1];
    final labels = ['Detal', 'Mayorista'];
    final colores = [ForesasColors.verdeNatural, const Color(0xFF1565C0)];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final dona = SizedBox(
              width: 166,
              height: 166,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size.square(166),
                    painter: _DonutPainter(
                      valores: importes,
                      colores: colores,
                      seleccionado: _seleccionado,
                      isDark: widget.isDark,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(38),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          labels[_seleccionado],
                          style: const TextStyle(
                            fontSize: 12,
                            color: ForesasColors.textoSecundario,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _formatCop(importes[_seleccionado]),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
            final leyenda = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(2, (index) {
                final selected = _seleccionado == index;
                return InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _seleccionado = index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: colores[index],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                labels[index],
                                style: TextStyle(
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              Text(
                                '${cantidades[index]} ventas · '
                                '${_formatCop(importes[index])}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: ForesasColors.textoSecundario,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            );

            if (constraints.maxWidth < 420) {
              return Column(
                children: [
                  dona,
                  const SizedBox(height: 8),
                  leyenda,
                  const Divider(),
                  Text(
                    'Total del mes: ${_formatCop(total)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              );
            }
            return Row(
              children: [
                dona,
                const SizedBox(width: 12),
                Expanded(child: leyenda),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> valores;
  final List<Color> colores;
  final int seleccionado;
  final bool isDark;

  const _DonutPainter({
    required this.valores,
    required this.colores,
    required this.seleccionado,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width - 26,
      height: size.height - 26,
    );
    final track = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withAlpha(22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 17;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);

    final total = valores.fold<double>(0, (sum, value) => sum + value);
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (var index = 0; index < valores.length; index++) {
      final sweep = valores[index] / total * math.pi * 2;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = colores[index]
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.butt
          ..strokeWidth = index == seleccionado ? 21 : 17,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      !listEquals(oldDelegate.valores, valores) ||
      oldDelegate.seleccionado != seleccionado ||
      oldDelegate.isDark != isDark;
}

// ══════════════════════════════════════════════════════════════
// Selector de periodo (Día · Semana · Mes · Año)
// ══════════════════════════════════════════════════════════════
class _SelectorPeriodo extends StatelessWidget {
  final bool isDark;
  const _SelectorPeriodo({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<DashboardProvider>();
    final periodos = PeriodoDashboard.values;
    final labels = ['Día', 'Semana', 'Mes', 'Año'];

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Theme.of(context).colorScheme.surfaceContainerLow
            : ForesasColors.blanco,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE4EAE5)),
      ),
      child: Row(
        children: List.generate(periodos.length, (i) {
          final selected = prov.periodo == periodos[i];
          return Expanded(
            child: GestureDetector(
              onTap: () => prov.setPeriodo(periodos[i]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                margin: const EdgeInsets.all(4),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? ForesasColors.verdeOscuro
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    color: selected
                        ? ForesasColors.blanco
                        : ForesasColors.textoSecundario,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// Card de stock por tipo
// ══════════════════════════════════════════════════════════════
class _StockCard extends StatelessWidget {
  final String label;
  final double vendible;
  final double vencido;
  final String unidad;
  final Color color;
  final Color colorFondo;
  final IconData icon;

  const _StockCard({
    required this.label,
    required this.vendible,
    required this.vencido,
    required this.unidad,
    required this.color,
    required this.colorFondo,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colorFondo,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ForesasColors.textoSecundario,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${vendible.toStringAsFixed(1)} $unidad',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: color,
                    ),
                  ),
                  if (vencido > 0)
                    Text(
                      'Vencido: ${vencido.toStringAsFixed(1)} $unidad',
                      style: const TextStyle(
                        fontSize: 11,
                        color: ForesasColors.rosaFresa,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// Gráfica de tendencia de ventas (últimos 7 días) — CustomPainter
// ══════════════════════════════════════════════════════════════
class _GraficaTendencia extends StatelessWidget {
  final List<PuntoTendenciaEntity> puntos;
  final bool isDark;

  const _GraficaTendencia({required this.puntos, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (puntos.isEmpty) {
      return const FoEmptyState(
        icon: Icons.show_chart,
        title: 'Sin datos',
        subtitle: 'No hay ventas en los últimos 7 días.',
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 140,
              child: CustomPaint(
                painter: _LineChartPainter(
                  puntos: puntos,
                  color: ForesasColors.verdeOscuro,
                  isDark: isDark,
                ),
                size: const Size(double.infinity, 140),
              ),
            ),
            const SizedBox(height: 6),
            // Etiquetas de día
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: puntos.map((p) {
                final dia = p.dia.length >= 10 ? p.dia.substring(8, 10) : p.dia;
                return Text(
                  dia,
                  style: const TextStyle(
                    fontSize: 10,
                    color: ForesasColors.textoSecundario,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<PuntoTendenciaEntity> puntos;
  final Color color;
  final bool isDark;

  _LineChartPainter({
    required this.puntos,
    required this.color,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (puntos.isEmpty) return;

    final maxImporte = puntos
        .map((p) => p.importe)
        .reduce(math.max)
        .clamp(1, double.infinity);
    final w = size.width;
    final h = size.height;
    final step = w / (puntos.length - 1).clamp(1, puntos.length);

    // Área bajo la línea
    final fillPaint = Paint()
      ..color = color.withAlpha(isDark ? 40 : 30)
      ..style = PaintingStyle.fill;
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final dotBg = Paint()
      ..color = isDark ? const Color(0xFF1C2820) : Colors.white
      ..style = PaintingStyle.fill;
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withAlpha(16)
      ..strokeWidth = 1;

    // Líneas de cuadrícula horizontales
    for (int i = 1; i <= 3; i++) {
      final y = h * (1 - i / 4);
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    Offset point(int i) {
      final x = puntos.length == 1 ? w / 2 : i * step;
      final y = h - (puntos[i].importe / maxImporte * h * 0.9);
      return Offset(x, y);
    }

    // Área rellena
    final fillPath = Path();
    fillPath.moveTo(point(0).dx, h);
    for (int i = 0; i < puntos.length; i++) {
      fillPath.lineTo(point(i).dx, point(i).dy);
    }
    fillPath.lineTo(point(puntos.length - 1).dx, h);
    fillPath.close();
    canvas.drawPath(fillPath, fillPaint);

    // Línea
    final linePath = Path()..moveTo(point(0).dx, point(0).dy);
    for (int i = 1; i < puntos.length; i++) {
      linePath.lineTo(point(i).dx, point(i).dy);
    }
    canvas.drawPath(linePath, linePaint);

    // Puntos
    for (int i = 0; i < puntos.length; i++) {
      final o = point(i);
      canvas.drawCircle(o, 5, dotBg);
      canvas.drawCircle(o, 3.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter old) =>
      old.puntos != puntos || old.isDark != isDark;
}

// ══════════════════════════════════════════════════════════════
// Gráfica de distribución de stock (barras horizontales)
// ══════════════════════════════════════════════════════════════
class _GraficaStock extends StatelessWidget {
  final double fresca;
  final double congelada;
  final bool isDark;

  const _GraficaStock({
    required this.fresca,
    required this.congelada,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final total = fresca + congelada;
    if (total <= 0) return const SizedBox.shrink();

    final pctF = fresca / total;
    final pctC = congelada / total;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total: ${total.toStringAsFixed(1)} kg / bol.',
              style: const TextStyle(
                fontSize: 12,
                color: ForesasColors.textoSecundario,
              ),
            ),
            const SizedBox(height: 10),
            // Barra Fresca
            _barraStock(
              'Fresca',
              fresca,
              pctF,
              ForesasColors.verdeNatural,
              'kg',
            ),
            const SizedBox(height: 8),
            // Barra Congelada
            _barraStock(
              'Congelada',
              congelada,
              pctC,
              const Color(0xFF1565C0),
              'bol.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _barraStock(
    String label,
    double valor,
    double pct,
    Color color,
    String unidad,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            Text(
              '${valor.toStringAsFixed(1)} $unidad',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (_, bc) => Stack(
            children: [
              Container(
                width: bc.maxWidth,
                height: 10,
                decoration: BoxDecoration(
                  color: color.withAlpha(isDark ? 50 : 30),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Container(
                width: bc.maxWidth * pct.clamp(0.0, 1.0),
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════
// Sheet: Reporte de ventas por rango de fechas
// ══════════════════════════════════════════════════════════════
class _ReporteFechasSheet extends StatefulWidget {
  const _ReporteFechasSheet();

  @override
  State<_ReporteFechasSheet> createState() => _ReporteFechasSheetState();
}

class _ReporteFechasSheetState extends State<_ReporteFechasSheet> {
  final _desdeCtrl = TextEditingController();
  final _hastaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final hoy = DateTime.now();
    _desdeCtrl.text = hoy
        .subtract(const Duration(days: 30))
        .toIso8601String()
        .substring(0, 10);
    _hastaCtrl.text = hoy.toIso8601String().substring(0, 10);
  }

  @override
  void dispose() {
    _desdeCtrl.dispose();
    _hastaCtrl.dispose();
    super.dispose();
  }

  Future<void> _buscar() async => context
      .read<DashboardProvider>()
      .cargarReporte(_desdeCtrl.text, _hastaCtrl.text);

  Future<void> _pick(TextEditingController ctrl) async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(ctrl.text) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (d != null) ctrl.text = d.toIso8601String().substring(0, 10);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<DashboardProvider>();
    final r = prov.reporte;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.95,
      builder: (_, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const FoSheetHandle(),
          const SizedBox(height: 8),
          const FoSectionHeader(title: 'Reporte de ventas por fechas'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FoTextField(
                  controller: _desdeCtrl,
                  label: 'Desde',
                  prefixIcon: Icons.calendar_today,
                  readOnly: true,
                  onTap: () => _pick(_desdeCtrl),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FoTextField(
                  controller: _hastaCtrl,
                  label: 'Hasta',
                  prefixIcon: Icons.calendar_today,
                  readOnly: true,
                  onTap: () => _pick(_hastaCtrl),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FoFilledButton(
            label: 'Consultar',
            icon: Icons.search,
            loading: prov.loadingReporte,
            backgroundColor: ForesasColors.verdeOscuro,
            onPressed: _buscar,
          ),
          const SizedBox(height: 16),
          if (prov.error != null && r == null)
            FoEmptyState(
              icon: Icons.error_outline,
              title: 'Error',
              subtitle: prov.error,
              actionLabel: 'Reintentar',
              onAction: _buscar,
            )
          else if (r == null)
            const FoEmptyState(
              icon: Icons.bar_chart_outlined,
              title: 'Sin resultados',
              subtitle: 'Selecciona un rango y pulsa Consultar.',
            )
          else ...[
            // Totales
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _fila('Ventas', '${r.totales.totalVentas}'),
                    _fila('Importe', _formatCop(r.totales.totalImporte)),
                    _fila('Detal', '${r.totales.totalDetal}'),
                    _fila('Mayorista', '${r.totales.totalMayorista}'),
                    _fila('Agrupación', r.agrupacion),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Periodos
            ...r.periodos.map(
              (p) => Card(
                child: ListTile(
                  dense: true,
                  title: Text(p.periodo),
                  subtitle: Text(
                    '${p.cantidadVentas} ventas · D: ${p.ventasDetal} · M: ${p.ventasMayorista}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: ForesasColors.textoSecundario,
                    ),
                  ),
                  trailing: SizedBox(
                    width: 100,
                    child: Text(
                      _formatCop(p.importeTotal),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

  Widget _fila(String l, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          l,
          style: const TextStyle(
            color: ForesasColors.textoSecundario,
            fontSize: 13,
          ),
        ),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
