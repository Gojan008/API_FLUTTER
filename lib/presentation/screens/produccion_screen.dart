// ignore_for_file: use_build_context_synchronously
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../domain/entities/produccion_entity.dart';
import '../../domain/entities/producto_entity.dart';
import '../providers/produccion_provider.dart';
import '../providers/producto_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/widgets.dart';

// ══════════════════════════════════════════════════════════════
// Modelos ligeros para catálogos cargados en pantalla
// ══════════════════════════════════════════════════════════════
class _LoteFresco {
  final int idLote;
  final String numeroLote;
  final double cantidadDisponible;
  final String fechaVencimiento; // yyyy-mm-dd
  final String nombreCategoria;
  final String presentacion;

  const _LoteFresco({
    required this.idLote,
    required this.numeroLote,
    required this.cantidadDisponible,
    required this.fechaVencimiento,
    required this.nombreCategoria,
    required this.presentacion,
  });

  factory _LoteFresco.fromJson(Map<String, dynamic> j) => _LoteFresco(
    idLote: j['id_lote'] as int,
    numeroLote: j['numero_lote'] as String,
    cantidadDisponible: double.tryParse('${j['cantidad_disponible']}') ?? 0,
    fechaVencimiento: (j['fecha_vencimiento'] as String).substring(0, 10),
    nombreCategoria: j['nombre_categoria'] as String? ?? '',
    presentacion: j['presentacion'] as String? ?? '',
  );

  String get etiqueta =>
      '$numeroLote · ${cantidadDisponible.toStringAsFixed(1)} kg'
      ' · vence $fechaVencimiento'
      ' ($nombreCategoria $presentacion)';
}

class _Ubicacion {
  final int idUbicacion;
  final String nombre;
  const _Ubicacion({required this.idUbicacion, required this.nombre});
  factory _Ubicacion.fromJson(Map<String, dynamic> j) => _Ubicacion(
    idUbicacion: j['id_ubicacion'] as int,
    nombre: j['nombre_ubicacion'] as String,
  );
}

// ══════════════════════════════════════════════════════════════
// Pantalla principal
// ══════════════════════════════════════════════════════════════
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
          indicatorColor: ForesasColors.verdeOscuro,
          labelColor: ForesasColors.verdeOscuro,
          unselectedLabelColor: ForesasColors.textoSecundario,
          tabs: const [
            Tab(icon: Icon(Icons.list_alt_outlined), text: 'Historial'),
            Tab(icon: Icon(Icons.add_circle_outline), text: 'Nueva'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              const _HistorialTab(),
              canRegistrar
                  ? const _NuevaTab()
                  : const FoEmptyState(
                      icon: Icons.lock_outline,
                      title: 'Sin permiso',
                      subtitle: 'No tienes permiso para registrar producción.',
                    ),
            ],
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════
// PESTAÑA 1 — Historial
// ══════════════════════════════════════════════════════════════
class _HistorialTab extends StatefulWidget {
  const _HistorialTab();

  @override
  State<_HistorialTab> createState() => _HistorialTabState();
}

class _HistorialTabState extends State<_HistorialTab> {
  final _searchCtrl = TextEditingController();
  String? _estadoFiltro;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() => context.read<ProduccionProvider>().cargar(
    busqueda: _searchCtrl.text,
    estado: _estadoFiltro,
  );

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ProduccionProvider>();

    return Column(
      children: [
        // ── Buscador + filtro ──────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: FoSearchBar(
                  controller: _searchCtrl,
                  hint: 'Buscar lote o usuario…',
                  onChanged: (_) => _reload(),
                  onClear: () {
                    _searchCtrl.clear();
                    _reload();
                  },
                ),
              ),
              const SizedBox(width: 8),
              // SizedBox fijo → evita assert input_decorator:973 en Row
              SizedBox(
                width: 148,
                child: DropdownButtonFormField<String?>(
                  initialValue: _estadoFiltro,
                  decoration: const InputDecoration(labelText: 'Estado'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Todos')),
                    DropdownMenuItem(
                      value: 'En proceso',
                      child: Text('En proceso'),
                    ),
                    DropdownMenuItem(
                      value: 'Finalizada',
                      child: Text('Finalizada'),
                    ),
                    DropdownMenuItem(value: 'Anulada', child: Text('Anulada')),
                  ],
                  onChanged: (v) {
                    setState(() => _estadoFiltro = v);
                    _reload();
                  },
                ),
              ),
            ],
          ),
        ),

        // ── Lista ─────────────────────────────────────────
        Expanded(
          child: prov.loading
              ? const FoLoadingState(label: 'Cargando producciones…')
              : RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: prov.producciones.isEmpty
                      ? const FoEmptyState(
                          icon: Icons.blender_outlined,
                          title: 'Sin producciones',
                          subtitle:
                              'No hay registros con los filtros actuales.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                          itemCount: prov.producciones.length,
                          itemBuilder: (_, i) =>
                              _ProduccionTile(item: prov.producciones[i]),
                        ),
                ),
        ),
      ],
    );
  }
}

// ── Tile de la lista ────────────────────────────────────────
class _ProduccionTile extends StatelessWidget {
  final ProduccionEntity item;
  const _ProduccionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final p = item;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: ForesasColors.verdeOscuroContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.blender_outlined,
            color: ForesasColors.verdeOscuro,
            size: 20,
          ),
        ),
        title: Text(
          'Lote origen: ${p.numeroLote}',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          '${p.cantidadAProcesar.toStringAsFixed(1)} kg · '
          '${p.fechaProduccion.toLocal().toString().substring(0, 16)}\n'
          '${p.usuario}',
          style: const TextStyle(
            color: ForesasColors.textoSecundario,
            fontSize: 12,
          ),
        ),
        isThreeLine: true,
        trailing: FoEstadoChip(estado: p.estado),
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => _DetalleSheet(idProduccion: p.idProduccion),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// Sheet de DETALLE (Read + Update + Delete/Anular + Finalizar)
// Carga datos frescos del servidor al abrir.
// ══════════════════════════════════════════════════════════════
class _DetalleSheet extends StatefulWidget {
  final int idProduccion;
  const _DetalleSheet({required this.idProduccion});

  @override
  State<_DetalleSheet> createState() => _DetalleSheetState();
}

class _DetalleSheetState extends State<_DetalleSheet> {
  ProduccionEntity? _prod;
  bool _cargando = true;
  String? _errorCarga;

  // Estados de sub-vistas
  bool _modoEditar = false;
  bool _modoFinalizar = false;

  // Controladores de edición
  final _obsCtrl = TextEditingController();
  final _mermaEstCtrl = TextEditingController();
  final _cantEstCtrl = TextEditingController();

  // Datos para finalizar
  List<_ItemSalida> _itemsSalida = [];
  List<ProductoEntity> _congelados = [];
  List<_Ubicacion> _ubicaciones = [];

  @override
  void initState() {
    super.initState();
    _cargarDetalle();
  }

  @override
  void dispose() {
    _obsCtrl.dispose();
    _mermaEstCtrl.dispose();
    _cantEstCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDetalle() async {
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      final p = await context.read<ProduccionProvider>().repository.detalle(
        widget.idProduccion,
      );
      if (mounted) {
        setState(() {
          _prod = p;
          _cargando = false;
          _obsCtrl.text = p.observaciones ?? '';
          _mermaEstCtrl.text = p.mermaEstimada?.toStringAsFixed(2) ?? '';
          _cantEstCtrl.text =
              p.cantidadEstimadaCongelada?.toStringAsFixed(2) ?? '';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _errorCarga = '$e';
        });
      }
    }
  }

  Future<void> _cargarDatosFinalizar() async {
    // Productos congelados
    _congelados = context
        .read<ProductoProvider>()
        .productos
        .where((p) => p.tipoProducto == 'Congelada' && p.estado)
        .toList();

    // Ubicaciones desde la API
    try {
      final raw = await ApiClient.get(
        '/api/catalogos/ubicaciones?estado=true',
      ) as List<dynamic>;
      _ubicaciones = raw
          .map((e) => _Ubicacion.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      _ubicaciones = [
        const _Ubicacion(idUbicacion: 1, nombre: 'Módulo 315'),
        const _Ubicacion(idUbicacion: 2, nombre: 'Módulo 366'),
      ];
    }

    // Inicializar con un ítem de salida vacío
    if (_itemsSalida.isEmpty) {
      _itemsSalida = [_ItemSalida()];
    }
  }

  // ── Guardar edición ─────────────────────────────────────
  Future<void> _guardarEdicion() async {
    final datos = <String, dynamic>{
      if (_obsCtrl.text.trim().isNotEmpty)
        'observaciones': _obsCtrl.text.trim()
      else
        'observaciones': null,
      if (_mermaEstCtrl.text.trim().isNotEmpty)
        'merma_estimada': double.tryParse(_mermaEstCtrl.text.trim()),
      if (_cantEstCtrl.text.trim().isNotEmpty)
        'cantidad_estimada_congelada': double.tryParse(
          _cantEstCtrl.text.trim(),
        ),
    };
    final ok = await context.read<ProduccionProvider>().editar(
      widget.idProduccion,
      datos,
    );
    if (!mounted) return;
    if (ok) {
      _snack('Producción actualizada.');
      setState(() => _modoEditar = false);
      _cargarDetalle();
    } else {
      _snackError(
        context.read<ProduccionProvider>().error ?? 'Error al actualizar',
      );
    }
  }

  // ── Finalizar ───────────────────────────────────────────
  Future<void> _finalizar(double merma) async {
    // Validar ítems
    for (final item in _itemsSalida) {
      if (item.idProducto == null ||
          item.cantCtrl.text.trim().isEmpty ||
          item.loteCtrl.text.trim().isEmpty ||
          item.vencCtrl.text.trim().isEmpty ||
          item.idUbicacion == null) {
        _snackError('Complete todos los campos de cada ítem de salida.');
        return;
      }
    }

    final obtenidos = _itemsSalida
        .map(
          (i) => {
            'id_producto': i.idProducto,
            'cantidad_obtenida': double.tryParse(i.cantCtrl.text.trim()) ?? 0,
            'numero_lote': i.loteCtrl.text.trim(),
            'fecha_vencimiento': i.vencCtrl.text.trim(),
            'tipo_empaque': 'Bolsa',
            'id_ubicacion': i.idUbicacion,
          },
        )
        .toList();

    final ok = await context.read<ProduccionProvider>().finalizar(
      widget.idProduccion,
      {'merma': merma, 'obtenidos': obtenidos},
    );
    if (!mounted) return;
    if (ok) {
      _snack('Producción finalizada y lotes creados.');
      setState(() {
        _modoFinalizar = false;
        _itemsSalida = [];
      });
      _cargarDetalle();
    } else {
      _snackError(
        context.read<ProduccionProvider>().error ?? 'Error al finalizar',
      );
    }
  }

  // ── Anular ──────────────────────────────────────────────
  Future<void> _confirmarAnular() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Anular producción'),
        content: const Text(
          '¿Seguro que deseas anular esta producción? No se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Anular'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    final ok = await context.read<ProduccionProvider>().anular(
      widget.idProduccion,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context); // cierra sheet
      _snack('Producción anulada.');
    } else {
      _snackError(
        context.read<ProduccionProvider>().error ?? 'Error al anular',
      );
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(msg)));

  void _snackError(String msg) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );

  // ── UI ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.97,
      builder: (_, scroll) {
        if (_cargando) {
          return const Center(child: FoLoadingState(label: 'Cargando…'));
        }
        if (_errorCarga != null) {
          return FoEmptyState(
            icon: Icons.error_outline,
            title: 'Error al cargar',
            subtitle: _errorCarga,
            actionLabel: 'Reintentar',
            onAction: _cargarDetalle,
          );
        }
        final p = _prod!;
        return ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            const FoSheetHandle(),
            const SizedBox(height: 8),
            _buildCabecera(p),
            const Divider(height: 24),
            if (_modoEditar && p.estado == 'En proceso')
              _buildFormEditar()
            else if (_modoFinalizar && p.estado == 'En proceso')
              _buildFormFinalizar(p)
            else ...[
              _buildVista(p),
              const SizedBox(height: 20),
              _buildBotones(p),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCabecera(ProduccionEntity p) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Producción #${p.idProduccion}',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                'Lote: ${p.numeroLote}',
                style: const TextStyle(color: ForesasColors.textoSecundario),
              ),
              Text(
                p.fechaProduccion.toLocal().toString().substring(0, 16),
                style: const TextStyle(
                  color: ForesasColors.textoSecundario,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        FoEstadoChip(estado: p.estado),
      ],
    );
  }

  Widget _buildVista(ProduccionEntity p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fila(
          'Cantidad a procesar',
          '${p.cantidadAProcesar.toStringAsFixed(1)} kg',
        ),
        if (p.mermaEstimada != null)
          _fila('Merma estimada', '${p.mermaEstimada!.toStringAsFixed(1)} kg'),
        if (p.cantidadEstimadaCongelada != null)
          _fila(
            'Est. congelada',
            '${p.cantidadEstimadaCongelada!.toStringAsFixed(1)} bol.',
          ),
        if (p.merma != null)
          _fila('Merma real', '${p.merma!.toStringAsFixed(1)} kg'),
        if (p.stockLoteOrigen > 0)
          _fila(
            'Stock lote origen',
            '${p.stockLoteOrigen.toStringAsFixed(1)} kg',
          ),
        if (p.fechaFinalizacion != null)
          _fila(
            'Finalización',
            p.fechaFinalizacion!.toLocal().toString().substring(0, 16),
          ),
        if (p.observaciones?.isNotEmpty == true)
          _fila('Observaciones', p.observaciones!),
        _fila('Registrado por', p.usuario),

        // Lotes / ítems obtenidos
        if (p.detalle.isNotEmpty) ...[
          const Divider(height: 20),
          const FoSectionHeader(title: 'Lotes obtenidos'),
          ...p.detalle.map(
            (d) => Card(
              child: ListTile(
                dense: true,
                leading: const Icon(
                  Icons.ac_unit,
                  color: ForesasColors.verdeNatural,
                ),
                title: Text(
                  '${d.nombreCategoria} ${d.tipoProducto} · ${d.presentacion}',
                ),
                subtitle: d.numeroLote != null ? Text(d.numeroLote!) : null,
                trailing: Text(
                  '${d.cantidadObtenida.toStringAsFixed(1)} ${d.unidadMedida}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFormEditar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FoSectionHeader(
          title: 'Editar producción',
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 10),
        FoTextField(
          controller: _obsCtrl,
          label: 'Observaciones',
          prefixIcon: Icons.notes_outlined,
          maxLines: 2,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FoTextField(
                controller: _mermaEstCtrl,
                label: 'Merma estimada',
                suffixText: 'kg',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FoTextField(
                controller: _cantEstCtrl,
                label: 'Est. congelada',
                suffixText: 'bol.',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FoButtonRow(
          confirmLabel: 'Guardar cambios',
          confirmIcon: Icons.save_outlined,
          loading: context.watch<ProduccionProvider>().loading,
          onCancel: () => setState(() => _modoEditar = false),
          onConfirm: _guardarEdicion,
        ),
      ],
    );
  }

  Widget _buildFormFinalizar(ProduccionEntity p) {
    final loading = context.watch<ProduccionProvider>().loading;
    final mermaCtrl = TextEditingController(
      text: p.mermaEstimada?.toStringAsFixed(1) ?? '0',
    );

    return StatefulBuilder(
      builder: (ctx, setLocal) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FoSectionHeader(
              title: 'Finalizar producción #${p.idProduccion}',
              color: ForesasColors.verdeOscuro,
            ),
            const SizedBox(height: 10),

            // Merma real
            FoTextField(
              controller: mermaCtrl,
              label: 'Merma real (kg)',
              prefixIcon: Icons.trending_down,
              suffixText: 'kg',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
            ),
            const SizedBox(height: 14),

            // Ítems de salida (pueden ser varios productos congelados)
            Row(
              children: [
                const Expanded(
                  child: FoSectionHeader(title: 'Productos obtenidos'),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Agregar ítem'),
                  onPressed: () =>
                      setLocal(() => _itemsSalida.add(_ItemSalida())),
                ),
              ],
            ),

            ..._itemsSalida.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              return _ItemSalidaForm(
                key: ValueKey(item),
                item: item,
                congelados: _congelados,
                ubicaciones: _ubicaciones,
                onRemove: _itemsSalida.length > 1
                    ? () => setLocal(() => _itemsSalida.removeAt(idx))
                    : null,
              );
            }),

            const SizedBox(height: 16),
            FoButtonRow(
              cancelLabel: 'Cancelar',
              confirmLabel: 'Finalizar y crear lotes',
              confirmIcon: Icons.check_circle_outline,
              loading: loading,
              onCancel: () => setState(() => _modoFinalizar = false),
              onConfirm: () =>
                  _finalizar(double.tryParse(mermaCtrl.text.trim()) ?? 0),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBotones(ProduccionEntity p) {
    final auth = context.read<AuthProvider>();
    final canEditar = auth.puede('Producción', 'Editar');
    final canFinalizar = auth.puede('Producción', 'Finalizar');
    final canAnular = auth.puede('Producción', 'Anular');
    final enProceso = p.estado == 'En proceso';

    return Column(
      children: [
        if (enProceso) ...[
          if (canFinalizar)
            FoFilledButton(
              label: 'Finalizar producción',
              icon: Icons.check_circle_outline,
              backgroundColor: ForesasColors.verdeOscuro,
              onPressed: () async {
                await _cargarDatosFinalizar();
                if (mounted) setState(() => _modoFinalizar = true);
              },
            ),
          if (canFinalizar) const SizedBox(height: 8),
          if (canEditar)
            FoOutlinedButton(
              label: 'Editar datos',
              icon: Icons.edit_outlined,
              onPressed: () => setState(() => _modoEditar = true),
            ),
          if (canEditar) const SizedBox(height: 8),
          if (canAnular)
            FoOutlinedButton(
              label: 'Anular producción',
              icon: Icons.cancel_outlined,
              color: Theme.of(context).colorScheme.error,
              onPressed: _confirmarAnular,
            ),
          const SizedBox(height: 8),
        ],
        FoFilledButton(
          label: 'Cerrar',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _fila(String label, String valor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: ForesasColors.textoSecundario,
            fontSize: 13,
          ),
        ),
        Flexible(
          child: Text(
            valor,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// Modelo de un ítem de salida en el formulario de finalización
// ══════════════════════════════════════════════════════════════
class _ItemSalida {
  int? idProducto;
  int? idUbicacion;
  final cantCtrl = TextEditingController();
  final loteCtrl = TextEditingController();
  final vencCtrl = TextEditingController();
}

// ══════════════════════════════════════════════════════════════
// Widget para un ítem de salida (producto congelado obtenido)
// ══════════════════════════════════════════════════════════════
class _ItemSalidaForm extends StatefulWidget {
  final _ItemSalida item;
  final List<ProductoEntity> congelados;
  final List<_Ubicacion> ubicaciones;
  final VoidCallback? onRemove;

  const _ItemSalidaForm({
    super.key,
    required this.item,
    required this.congelados,
    required this.ubicaciones,
    this.onRemove,
  });

  @override
  State<_ItemSalidaForm> createState() => _ItemSalidaFormState();
}

class _ItemSalidaFormState extends State<_ItemSalidaForm> {
  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final cs = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          // Cabecera del ítem + botón eliminar
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ítem ${widget.congelados.isEmpty ? '' : '(congelado)'}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: ForesasColors.verdeOscuro,
                  ),
                ),
              ),
              if (widget.onRemove != null)
                IconButton(
                  icon: Icon(
                    Icons.remove_circle_outline,
                    color: cs.error,
                    size: 20,
                  ),
                  onPressed: widget.onRemove,
                  tooltip: 'Eliminar ítem',
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Producto congelado — ancho completo en Column → no hay assert
          SizedBox(
            width: double.infinity,
            child: DropdownButtonFormField<int>(
              initialValue: item.idProducto,
              decoration: const InputDecoration(
                labelText: 'Producto congelado',
                prefixIcon: Icon(Icons.ac_unit),
              ),
              items: widget.congelados
                  .map(
                    (p) => DropdownMenuItem<int>(
                      value: p.idProducto,
                      child: Text(
                        '${p.nombreCategoria} ${p.presentacion}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => item.idProducto = v),
            ),
          ),
          const SizedBox(height: 10),

          // Cantidad y número de lote en fila
          Row(
            children: [
              Expanded(
                child: FoTextField(
                  controller: item.cantCtrl,
                  label: 'Cant. obtenida',
                  suffixText: 'bolsas',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d+\.?\d{0,2}'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FoTextField(
                  controller: item.loteCtrl,
                  label: 'N.º lote',
                  prefixIcon: Icons.qr_code,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Fecha vencimiento y ubicación en fila
          Row(
            children: [
              Expanded(
                child: FoTextField(
                  controller: item.vencCtrl,
                  label: 'Vencimiento',
                  prefixIcon: Icons.calendar_today,
                  readOnly: true,
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 90)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                    );
                    if (d != null) {
                      item.vencCtrl.text = d.toIso8601String().substring(0, 10);
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              // SizedBox fijo para el dropdown de ubicación dentro de Row
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<int>(
                  initialValue: item.idUbicacion,
                  decoration: const InputDecoration(labelText: 'Ubicación'),
                  items: widget.ubicaciones
                      .map(
                        (u) => DropdownMenuItem<int>(
                          value: u.idUbicacion,
                          child: Text(
                            u.nombre,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => item.idUbicacion = v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// PESTAÑA 2 — Nueva producción (formulario de inicio)
// ══════════════════════════════════════════════════════════════
class _NuevaTab extends StatefulWidget {
  const _NuevaTab();

  @override
  State<_NuevaTab> createState() => _NuevaTabState();
}

class _NuevaTabState extends State<_NuevaTab> {
  final _formKey = GlobalKey<FormState>();
  final _cantCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();
  final _mermaEstCtrl = TextEditingController();
  final _cantEstCtrl = TextEditingController();

  _LoteFresco? _loteSeleccionado;
  List<_LoteFresco> _lotesFrescos = [];
  bool _cargandoLotes = false;

  @override
  void initState() {
    super.initState();
    _cargarLotes();
  }

  @override
  void dispose() {
    _cantCtrl.dispose();
    _obsCtrl.dispose();
    _mermaEstCtrl.dispose();
    _cantEstCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarLotes() async {
    setState(() => _cargandoLotes = true);
    try {
      final raw =
          await ApiClient.get('/api/catalogos/lotes-frescos') as List<dynamic>;
      if (mounted) {
        setState(() {
          _lotesFrescos = raw
              .map((e) => _LoteFresco.fromJson(e as Map<String, dynamic>))
              .toList();
          _cargandoLotes = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _cargandoLotes = false);
    }
  }

  Future<void> _iniciar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_loteSeleccionado == null) {
      _snack('Seleccione un lote origen', error: true);
      return;
    }

    final datos = <String, dynamic>{
      'id_lote_origen': _loteSeleccionado!.idLote,
      'cantidad_a_procesar': double.tryParse(_cantCtrl.text.trim()) ?? 0,
      if (_obsCtrl.text.trim().isNotEmpty)
        'observaciones': _obsCtrl.text.trim(),
      if (_mermaEstCtrl.text.trim().isNotEmpty)
        'merma_estimada': double.tryParse(_mermaEstCtrl.text.trim()),
      if (_cantEstCtrl.text.trim().isNotEmpty)
        'cantidad_estimada_congelada': double.tryParse(
          _cantEstCtrl.text.trim(),
        ),
    };

    final ok = await context.read<ProduccionProvider>().iniciar(datos);
    if (!mounted) return;
    if (ok) {
      _cantCtrl.clear();
      _obsCtrl.clear();
      _mermaEstCtrl.clear();
      _cantEstCtrl.clear();
      setState(() => _loteSeleccionado = null);
      _snack('Producción iniciada correctamente.');
      context.read<ProduccionProvider>().cargar();
      await _cargarLotes(); // refrescar lotes disponibles
    } else {
      _snack(
        context.read<ProduccionProvider>().error ?? 'Error al iniciar',
        error: true,
      );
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
    final procProv = context.watch<ProduccionProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FoSectionHeader(
              title: 'Iniciar nueva producción',
              trailing: null,
            ),

            // ── Selector de lote fresco ───────────────────
            if (_cargandoLotes)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(),
              )
            else if (_lotesFrescos.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Sin lotes frescos transformables disponibles.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Recargar',
                      onPressed: _cargarLotes,
                    ),
                  ],
                ),
              )
            else
              // Dropdown en SizedBox.expand → ancho acotado por el padre
              SizedBox(
                width: double.infinity,
                child: DropdownButtonFormField<_LoteFresco>(
                  initialValue: _loteSeleccionado,
                  decoration: const InputDecoration(
                    labelText: 'Lote origen (Fresca, transformable)',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                  items: _lotesFrescos
                      .map(
                        (l) => DropdownMenuItem<_LoteFresco>(
                          value: l,
                          child: Text(
                            l.etiqueta,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    setState(() => _loteSeleccionado = v);
                    // Pre-rellenar cantidad si está vacía
                    if (v != null && _cantCtrl.text.trim().isEmpty) {
                      _cantCtrl.text = v.cantidadDisponible.toStringAsFixed(1);
                    }
                  },
                  validator: (_) =>
                      _loteSeleccionado == null ? 'Seleccione un lote' : null,
                ),
              ),
            const SizedBox(height: 14),

            // ── Cantidad a procesar ───────────────────────
            FoTextField(
              controller: _cantCtrl,
              label: 'Cantidad a procesar (kg)',
              prefixIcon: Icons.scale_outlined,
              suffixText: 'kg',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              validator: (v) {
                final d = double.tryParse(v ?? '');
                if (d == null || d <= 0) return 'Ingrese cantidad mayor a 0';
                if (_loteSeleccionado != null &&
                    d > _loteSeleccionado!.cantidadDisponible) {
                  return 'Supera el stock del lote '
                      '(${_loteSeleccionado!.cantidadDisponible.toStringAsFixed(1)} kg)';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            // ── Estimados (opcionales) en fila ────────────
            Row(
              children: [
                Expanded(
                  child: FoTextField(
                    controller: _mermaEstCtrl,
                    label: 'Merma est. (kg)',
                    suffixText: 'kg',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FoTextField(
                    controller: _cantEstCtrl,
                    label: 'Est. congelada',
                    suffixText: 'bol.',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Observaciones ─────────────────────────────
            FoTextField(
              controller: _obsCtrl,
              label: 'Observaciones (opcional)',
              prefixIcon: Icons.notes_outlined,
              maxLines: 2,
            ),
            const SizedBox(height: 20),

            FoFilledButton(
              label: 'Iniciar producción',
              icon: Icons.play_arrow_rounded,
              loading: procProv.loading,
              onPressed: _lotesFrescos.isEmpty ? null : _iniciar,
            ),
          ],
        ),
      ),
    );
  }
}
