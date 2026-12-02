import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/produccion_entity.dart';
import '../providers/produccion_provider.dart';
import '../providers/producto_provider.dart';
import '../providers/auth_provider.dart';

class ProduccionScreen extends StatefulWidget {
  const ProduccionScreen({super.key});

  @override
  State<ProduccionScreen> createState() => _ProduccionScreenState();
}

class _ProduccionScreenState extends State<ProduccionScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProduccionProvider>().cargar();
      context.read<ProductoProvider>().cargarProductos();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final canRegistrar = auth.puede('Producción', 'Registrar');

    return Column(
      children: [
        TabBar(
          controller: _tab,
          tabs: const [
            Tab(icon: Icon(Icons.list_alt), text: 'Historial'),
            Tab(icon: Icon(Icons.add_circle_outline), text: 'Nueva'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              const _ListaProduccionTab(),
              canRegistrar
                  ? const _NuevaProduccionTab()
                  : const Center(
                      child: Text('Sin permiso para registrar producción.'),
                    ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Tab 1: Historial
// ─────────────────────────────────────────────────────────────
class _ListaProduccionTab extends StatelessWidget {
  const _ListaProduccionTab();

  Color _colorEstado(String e) => switch (e) {
    'En proceso' => Colors.orange,
    'Finalizada' => Colors.green,
    _ => Colors.grey,
  };

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ProduccionProvider>();
    if (prov.loading) return const Center(child: CircularProgressIndicator());

    return RefreshIndicator(
      onRefresh: () => context.read<ProduccionProvider>().cargar(),
      child: prov.producciones.isEmpty
          ? const Center(child: Text('Sin registros de producción'))
          : ListView.builder(
              itemCount: prov.producciones.length,
              itemBuilder: (_, i) {
                final p = prov.producciones[i];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _colorEstado(p.estado).withAlpha(40),
                      child: Icon(Icons.blender, color: _colorEstado(p.estado)),
                    ),
                    title: Text('Lote origen: ${p.numeroLote}'),
                    subtitle: Text(
                      '${p.cantidadAProcesar} kg · '
                      '${p.fechaProduccion.toLocal().toString().substring(0, 16)}',
                    ),
                    trailing: Chip(
                      label: Text(
                        p.estado,
                        style: TextStyle(
                          color: _colorEstado(p.estado),
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      backgroundColor: _colorEstado(p.estado).withAlpha(30),
                      side: BorderSide.none,
                    ),
                    onTap: () => _verDetalle(context, p),
                  ),
                );
              },
            ),
    );
  }

  void _verDetalle(BuildContext context, ProduccionEntity p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _DetalleProduccionSheet(produccion: p),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Modal detalle de producción
// ─────────────────────────────────────────────────────────────
class _DetalleProduccionSheet extends StatelessWidget {
  final ProduccionEntity produccion;
  const _DetalleProduccionSheet({required this.produccion});

  @override
  Widget build(BuildContext context) {
    final p = produccion;
    final cs = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (_, scroll) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: ListView(
          controller: scroll,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Producción #${p.idProduccion}',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text('Lote origen: ${p.numeroLote}'),
            Text(
              'Estado: ${p.estado}',
              style: TextStyle(
                color: p.estado == 'Finalizada'
                    ? Colors.green
                    : p.estado == 'En proceso'
                    ? Colors.orange
                    : Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Fecha: ${p.fechaProduccion.toLocal().toString().substring(0, 16)}',
            ),
            if (p.observaciones?.isNotEmpty == true)
              Text(
                'Obs: ${p.observaciones}',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            const Divider(height: 20),
            _filaDato('Cantidad a procesar', '${p.cantidadAProcesar} kg'),
            _filaDato('Merma', p.merma != null ? '${p.merma} kg' : '—'),
            _filaDato('Stock lote origen restante', '${p.stockLoteOrigen} kg'),
            if (p.fechaFinalizacion != null)
              _filaDato(
                'Finalización',
                p.fechaFinalizacion!.toLocal().toString().substring(0, 16),
              ),
            if (p.detalle.isNotEmpty) ...[
              const Divider(height: 20),
              Text(
                'Lotes obtenidos',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...p.detalle.map(
                (d) => Card(
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.ac_unit),
                    title: Text('${d.nombreCategoria} ${d.tipoProducto}'),
                    subtitle: Text(d.numeroLote ?? ''),
                    trailing: Text(
                      '${d.cantidadObtenida} ${d.unidadMedida}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            // Botón anular si está en proceso
            if (p.estado == 'En proceso')
              OutlinedButton.icon(
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Anular producción'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: cs.error,
                  side: BorderSide(color: cs.error),
                ),
                onPressed: () async {
                  final nav = Navigator.of(context);
                  final ok = await context.read<ProduccionProvider>().anular(
                    p.idProduccion,
                  );
                  nav.pop();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Producción anulada'
                            : context.read<ProduccionProvider>().error ??
                                  'Error',
                      ),
                      backgroundColor: ok
                          ? null
                          : Theme.of(context).colorScheme.error,
                    ),
                  );
                },
              ),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filaDato(String label, String valor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Text(valor, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────
// Tab 2: Registrar nueva producción
// ─────────────────────────────────────────────────────────────
class _NuevaProduccionTab extends StatefulWidget {
  const _NuevaProduccionTab();

  @override
  State<_NuevaProduccionTab> createState() => _NuevaProduccionTabState();
}

class _NuevaProduccionTabState extends State<_NuevaProduccionTab> {
  final _formKey = GlobalKey<FormState>();
  final _loteCtrl = TextEditingController();
  final _cantCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();

  @override
  void dispose() {
    _loteCtrl.dispose();
    _cantCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  Future<void> _iniciar() async {
    if (!_formKey.currentState!.validate()) return;
    final idLote = int.tryParse(_loteCtrl.text.trim());
    if (idLote == null) {
      _snack('ID de lote inválido', error: true);
      return;
    }

    final ok = await context.read<ProduccionProvider>().iniciar({
      'id_lote_origen': idLote,
      'cantidad_a_procesar': double.tryParse(_cantCtrl.text.trim()) ?? 0,
      'observaciones': _obsCtrl.text.trim().isEmpty
          ? null
          : _obsCtrl.text.trim(),
    });
    if (!mounted) return;
    if (ok) {
      _loteCtrl.clear();
      _cantCtrl.clear();
      _obsCtrl.clear();
      _snack('Producción iniciada correctamente.');
      context.read<ProduccionProvider>().cargar();
    } else {
      _snack(context.read<ProduccionProvider>().error ?? 'Error', error: true);
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: error ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final prodProv = context.watch<ProductoProvider>();
    // Productos Congelada para el selector de salida
    final congelados = prodProv.productos
        .where((p) => p.tipoProducto == 'Congelada' && p.estado)
        .toList();
    final prodProv2 = context.watch<ProduccionProvider>();
    // Producciones en proceso para finalizar
    final enProceso = prodProv2.producciones
        .where((p) => p.estado == 'En proceso')
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Iniciar producción ──
          Text(
            'Iniciar nueva producción',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _loteCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'ID del lote origen (Fresca)',
                    prefixIcon: Icon(Icons.inventory),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Ingrese el ID del lote'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cantCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Cantidad a procesar (kg)',
                    prefixIcon: Icon(Icons.scale),
                    border: OutlineInputBorder(),
                    suffixText: 'kg',
                  ),
                  validator: (v) {
                    final d = double.tryParse(v ?? '');
                    if (d == null || d <= 0) {
                      return 'Ingrese una cantidad mayor a 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _obsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Observaciones (opcional)',
                    prefixIcon: Icon(Icons.notes),
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Iniciar producción'),
                    onPressed: prodProv2.loading ? null : _iniciar,
                  ),
                ),
              ],
            ),
          ),

          // ── Finalizar producción en proceso ──
          if (enProceso.isNotEmpty) ...[
            const Divider(height: 32),
            Text(
              'Finalizar producción en proceso',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...enProceso.map(
              (prod) =>
                  _FinalizarCard(produccion: prod, congelados: congelados),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Card para finalizar una producción específica
// ─────────────────────────────────────────────────────────────
class _FinalizarCard extends StatefulWidget {
  final ProduccionEntity produccion;
  final List<dynamic> congelados;
  const _FinalizarCard({required this.produccion, required this.congelados});

  @override
  State<_FinalizarCard> createState() => _FinalizarCardState();
}

class _FinalizarCardState extends State<_FinalizarCard> {
  final _mermaCtrl = TextEditingController(text: '0');
  final _loteResCtrl = TextEditingController();
  final _cantResCtrl = TextEditingController();
  final _vencCtrl = TextEditingController();
  int? _idProdCongelada;
  int _idUbicacion = 1;
  bool _expandido = false;

  @override
  void dispose() {
    _mermaCtrl.dispose();
    _loteResCtrl.dispose();
    _cantResCtrl.dispose();
    _vencCtrl.dispose();
    super.dispose();
  }

  Future<void> _finalizar() async {
    if (_loteResCtrl.text.trim().isEmpty ||
        _cantResCtrl.text.trim().isEmpty ||
        _vencCtrl.text.trim().isEmpty ||
        _idProdCongelada == null) {
      _snack('Complete todos los campos de salida', error: true);
      return;
    }

    final ok = await context.read<ProduccionProvider>().finalizar(
      widget.produccion.idProduccion,
      {
        'merma': double.tryParse(_mermaCtrl.text.trim()) ?? 0,
        'obtenidos': [
          {
            'id_producto': _idProdCongelada,
            'cantidad_obtenida': double.tryParse(_cantResCtrl.text.trim()) ?? 0,
            'numero_lote': _loteResCtrl.text.trim(),
            'fecha_vencimiento': _vencCtrl.text.trim(),
            'tipo_empaque': 'Bolsa',
            'id_ubicacion': _idUbicacion,
          },
        ],
      },
    );
    if (!mounted) return;
    _snack(
      ok
          ? 'Producción finalizada y lote creado.'
          : context.read<ProduccionProvider>().error ?? 'Error',
      error: !ok,
    );
    if (ok) context.read<ProduccionProvider>().cargar();
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: error ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.produccion;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        initiallyExpanded: _expandido,
        onExpansionChanged: (v) => setState(() => _expandido = v),
        leading: const Icon(Icons.pending_actions, color: Colors.orange),
        title: Text('Prod. #${p.idProduccion} — ${p.numeroLote}'),
        subtitle: Text('${p.cantidadAProcesar} kg en proceso'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                // Merma
                TextFormField(
                  controller: _mermaCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Merma (kg)',
                    prefixIcon: Icon(Icons.trending_down),
                    border: OutlineInputBorder(),
                    isDense: true,
                    suffixText: 'kg',
                  ),
                ),
                const SizedBox(height: 10),
                // Producto congelado obtenido
                DropdownButtonFormField<int>(
                  initialValue: _idProdCongelada,
                  decoration: const InputDecoration(
                    labelText: 'Producto congelado obtenido',
                    prefixIcon: Icon(Icons.ac_unit),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: widget.congelados.map((p) {
                    return DropdownMenuItem<int>(
                      value: p.idProducto as int,
                      child: Text('${p.nombreCategoria} ${p.presentacion}'),
                    );
                  }).toList(),
                  onChanged: (v) => setState(() => _idProdCongelada = v),
                ),
                const SizedBox(height: 10),
                // Cantidad obtenida
                TextFormField(
                  controller: _cantResCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Cantidad obtenida (bolsas)',
                    prefixIcon: Icon(Icons.production_quantity_limits),
                    border: OutlineInputBorder(),
                    isDense: true,
                    suffixText: 'bolsas',
                  ),
                ),
                const SizedBox(height: 10),
                // Número de lote resultante
                TextFormField(
                  controller: _loteResCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Número de lote resultante',
                    prefixIcon: Icon(Icons.qr_code),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                // Fecha de vencimiento
                TextFormField(
                  controller: _vencCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Fecha vencimiento (YYYY-MM-DD)',
                    prefixIcon: Icon(Icons.calendar_today),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 90)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                    );
                    if (d != null) {
                      _vencCtrl.text = d.toIso8601String().substring(0, 10);
                    }
                  },
                  readOnly: true,
                ),
                const SizedBox(height: 10),
                // Ubicación
                DropdownButtonFormField<int>(
                  initialValue: _idUbicacion,
                  decoration: const InputDecoration(
                    labelText: 'Ubicación',
                    prefixIcon: Icon(Icons.place),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Módulo 315')),
                    DropdownMenuItem(value: 2, child: Text('Módulo 366')),
                  ],
                  onChanged: (v) => setState(() => _idUbicacion = v ?? 1),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Finalizar y crear lote'),
                    onPressed: context.watch<ProduccionProvider>().loading
                        ? null
                        : _finalizar,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
